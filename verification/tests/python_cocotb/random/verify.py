import os
import cocotb
from cocotb.handle import ArrayObject, LogicArrayObject
from cocotb.types import LogicArray
from cocotb.triggers import Timer
from typing import TYPE_CHECKING, Any, cast
import random
from enum import Enum
import verification.python_model.model as model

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
REG_MAX = int(os.getenv("REG_MAX", str(0xffffffff)))    # default max is 32 bit limit
IMM_MAX = int(os.getenv("IMM_MAX", str(0xfff)))         # default max is 12 bit limit

class InsType(Enum):
    R = 0
    I = 1
    S = 2
    B = 3
    J = 4
    U = 5

class IType(Enum):
    ARITHMETIC = 0
    MEMORY = 1
    CONTROL = 2
    OTHER = 3

ins_types = ["r", "i", "s", "b", "j", "u"]
ALLOWED = list(map(
    lambda x: InsType(ins_types.index(x)),
    filter(lambda x: x in ins_types, {c for c in os.getenv("ALLOWED", "").lower()})))


i_types = ["a", "m", "c", "o"]
IALLOWED = list(map(
    lambda x: IType(i_types.index(x)),
    filter(lambda x: x in i_types, {c for c in os.getenv("IALLOWED", "").lower()}))) if os.getenv("IALLOWED", "") else []

if len(ALLOWED) == 0:
    raise Exception("Please specify allowed instruction types, e.g. ALLOWED=r, ALLOWED=rbi, ...")
elif InsType.I in ALLOWED and len(IALLOWED) == 0:
    raise Exception("""Please specify allowed types of I-type instruction, e.g. IALLOWED=a, IALLOWED=amco, ...
    - a: arithmetic
    - m: memory
    - c: control
    - o: other""")

cocotb.log.info(f"Allowed types: {ALLOWED}")
if len(IALLOWED) != 0 and InsType.I in ALLOWED:
    cocotb.log.info(f"Allowed I-types: {IALLOWED}")


def generate_random_instruction(rng: random.Random, cpu: model.CPU) -> model.Instruction:
    chosen_type = rng.choice(ALLOWED)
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
        
        case InsType.I:
            chosen_i_type = rng.choice(IALLOWED)
            match chosen_i_type:
                case IType.ARITHMETIC:
                    opcode = 0b001_0011
                    rs1 = rng.randint(0, 31)
                    rd = rng.randint(0, 31)
                    funct3 = rng.randint(0, 7)
                    if funct3 == 0b001:
                        imm = rng.randint(0, 31)
                    elif funct3 == 0b101:
                        imm = rng.randint(0, 31) + ((rng.randint(0, 1) * 0b010_0000) << 5)  # 20 bit shift will put it in expected pos 25
                    else: imm = rng.randint(0, IMM_MAX)
                case IType.MEMORY:
                    opcode = 0b000_0011
                    rs1 = rng.randint(0, 31)
                    rd = rng.randint(0, 31)
                    funct3 = rng.choice([
                        0b000, 
                        0b100, 
                        0b001, 
                        0b101, 
                        0b010
                    ])
                    imm = rng.randint(0, IMM_MAX)
                # case IType.CONTROL:
                #     opcode = 0b110_0111
                # case IType.OTHER:
                #     opcode = 0b111_0011
                case _: raise Exception("Unsupported test instruction generated")

            instruction = opcode + \
                            (rd << 7) + \
                            (funct3 << 12) + \
                            (rs1 << 15) + \
                            (imm << 20)

            return model.I_type(instruction, cpu)
        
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
        v = rng.randint(0, REG_MAX)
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

    mem = cast(ArrayObject[LogicArray, LogicArrayObject], getattr(dut.ins_mem, "mem"))
    for i in range(len(instructions)):
        instruction = instructions[i]
        cpu.ins.write(i * 4, instruction.instruction)

        for j in range(4):
            mem[i*4 + j].value = cpu.ins.read(i*4 + j, 0b1000)  


    # Run generated instructions
    for i in range(len(instructions)):
        last_instruction = cpu.execute()

        # clock cycle, long enough to settle
        await Timer(CLOCK_PERIOD, "ns")
        dut.clk.value = 1
        await Timer(CLOCK_PERIOD, "ns")
        dut.clk.value = 0

        assert states_match(cpu, dut, last_instruction)
