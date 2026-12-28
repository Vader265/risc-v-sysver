import os
import cocotb
from cocotb.handle import ArrayObject, LogicArrayObject
from cocotb.types import LogicArray
from cocotb.triggers import Timer
from typing import TYPE_CHECKING, Any, cast
import random
from enum import Enum
import model

if TYPE_CHECKING:  
    from copra_stubs import Cpu as DUT
    from copra_stubs import *
else:  
    DUT = Any

# Arguments
INSTR_LEN = int(os.getenv("INSTR_LEN", "100"))
MAX_SEED = int(os.getenv("MAX_SEED", "100"))
CLOCK_PERIOD = int(os.getenv("CLOCK_PERIOD", "5"))
RANDOMISE_REG = os.getenv("RANDOMISE_REG", "") == "TRUE"

class InsType(Enum):
    R = 0
    I = 1
    S = 2
    B = 3
    J = 4
    U = 5

ins_types = ["r", "i", "s", "b", "j", "u"]
allowed = list(map(
    lambda x: InsType(ins_types.index(x)),
    filter(lambda x: x in ins_types, {c for c in os.getenv("ALLOWED", "").lower()})))

if len(allowed) == 0:
    raise Exception("Please specify allowed instruction types, e.g. ALLOWED=r, ALLOWED=rbi, ...")


def generate_random_instruction(rng: random.Random, cpu: model.CPU) -> model.Instruction:
    chosen_type = rng.choice(allowed)
    match chosen_type:
        case InsType.R:
            opcode = 0b011_0011
            funct3 = rng.randint(0, 7)
            funct7 = 0
            if funct3 in [0b000, 0b101]:
                funct7 = rng.choice([0b000_0000, 0b010_0000])
            rs1 = rng.randint(0, 31)
            rs2 = rng.randint(0, 31)
            rd = rng.randint(0, 31)

            instruction = opcode + \
                            (rd << 7) + \
                            (funct3 << 12) + \
                            (rs1 << 15) + \
                            (rs2 << 20) + \
                            (funct7 << 25)

            return model.R_type(instruction, cpu)
        
        # case InsType.I:
        #     pass
        # case InsType.S:
        #     pass
        # case InsType.B:
        #     pass
        # case InsType.J:
        #     pass
        # case InsType.U:
        #     pass
        case _:
            raise model.InvalidInstructionError()


def randomise_registers(rng: random.Random, cpu: model.CPU, dut: DUT):
    reg = cast(ArrayObject[LogicArray, LogicArrayObject], getattr(dut.rg, "register"))
    for i in range(1, 32):
        v = rng.randint(0, 31)
        reg[i].value = v
        cpu.R.write(i, v)


def states_match(cpu: model.CPU, dut: DUT, last_instruction: model.Instruction | None) -> bool:
    # check registers
    reg = cast(ArrayObject[LogicArray, LogicArrayObject], getattr(dut.rg, "register"))
    for i in range(32):
        if (reg[i].value.to_unsigned() & 0xffffffff) != (cpu.R.read(i) & 0xffffffff): 
            if last_instruction: cocotb.log.info(f"Failure after: {vars(last_instruction)}")
            cocotb.log.info(f"Model registers: {[cpu.R.read(i) for i in range(32)]}")
            cocotb.log.info(f"- Sim registers: {[reg[i].value.to_unsigned() for i in range(32)]}")
            return False
    return True


async def reset(dut: DUT):
    dut.clk.value = 0
    await Timer(CLOCK_PERIOD, "ns")
    dut.reset.value = 1
    await Timer(CLOCK_PERIOD, "ns")
    dut.reset.value = 0
    await Timer(CLOCK_PERIOD, "ns")
    dut.reset.value = 1


# Test
@cocotb.test()
@cocotb.parametrize(seed=range(MAX_SEED))
async def random_tests(dut: DUT, seed: int):
    rng = random.Random(seed)
    cpu = model.CPU()

    await reset(dut)
    if RANDOMISE_REG:
        randomise_registers(rng, cpu, dut)

    instructions: list[model.Instruction] = []
    for _ in range(INSTR_LEN):
        instructions.append(generate_random_instruction(rng, cpu))

    for i in range(len(instructions)):
        instruction = instructions[i]
        cpu.ins.write(i, instruction.instruction)
        mem = cast(ArrayObject[LogicArray, LogicArrayObject], getattr(dut.ins_mem, "mem"))
        mem[i].value = instruction.instruction

    # Run generated instructions
    for i in range(len(instructions)):
        last_instruction = cpu.execute()

        # clock cycle, long enough to settle
        await Timer(CLOCK_PERIOD, "ns")
        dut.clk.value = 1
        await Timer(CLOCK_PERIOD, "ns")
        dut.clk.value = 0

        assert states_match(cpu, dut, last_instruction)
