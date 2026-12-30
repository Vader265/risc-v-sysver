"""
Python RISC-V RV32I subset emulator to check against RTL core.
"""

from abc import ABC, abstractmethod
from typing import Callable
from math import log2

class Memory:
    def __init__(self, size: int, width: int):
        self.data = [0] * size
        self.size = size
        self.width = width
        self.mask = 0xffffffff

    def write(self, addr: int, data: int, write_lanes: int = 0xf):
        wl = lane_bools(write_lanes)
        d = extract_bit_ranges(data, [(i * 8 + 7, i * 8) for i in range(4)])
        for i in range(4):
            if wl[i] and self.size > addr + i:
                self.data[addr + i] = d[i]

    def read(self, addr: int, read_lanes: int = 0xf) -> int:
        result = 0
        rl = lane_bools(read_lanes)
        for i in range(4):
            if rl[i]:
                if self.size > addr + i:
                    result |= self.data[addr + i] << i * 8
                else: raise Exception(f"Read lanes exceed memory bound: {self.size} <= {addr} + {i}")

        return result & self.mask


class RegFile:
    def __init__(self, size: int, width: int):
        self.data = [0] * size
        self.size = size
        self.width = width
        self.mask = 0xffffffff

    def write(self, addr: int, data: int):
        self.data[addr % self.size] = data & self.mask

    def read(self, addr: int) -> int:
        if addr == 0: return 0
        return self.data[addr % self.size] & self.mask


# Stores CPU state
class CPU:
    def __init__(self, size: int = 1024):
        self.pc = 0
        self.R = RegFile(32, 32)        # registers
        self.ins = Memory(size, 8)      # instruction mem
        self.data = Memory(size, 8)     # data mem
        self.active = False

    def start(self):
        self.active = True
        while self.active:
            self.execute()

    def execute(self) -> Instruction | None:
        try:
            next_instruction = Instruction.decode(self.ins.read(self.pc), self)
            next_instruction.execute()
            return next_instruction
        except InvalidInstructionError as e:
            self.active = False
            if e.instruction != 0:
                raise e


def lane_bools(b: int) -> list[bool]:
    if b == 0: return [False]
    ranges = [(i, i) for i in range(int(log2(b)) + 1)][::-1]
    result = list(map(bool, extract_bit_ranges(b, ranges)))
    while len(result) < 4: result = [False] + result
    return result


def extract_bit_ranges(instruction: int, ranges: list[tuple[int, int]]):
    result: list[int] = []
    for r in ranges:
        msb, lsb = r
        ext = instruction >> lsb
        ext &= (2 ** (msb - lsb + 1) - 1)   # mask of all 1s
        result.append(ext)
    return result


# right shift (sign extend)
def rse(i: int, amount: int) -> int:
    amount &= 0x1f
    return (to_signed(i) >> amount) & 0xffffffff

# right shift (zero extend)
def rze(i: int, amount: int):
    amount &= 0x1f      # only five bits
    i &= 2 ** 32 - 1    # get 32 bits
    i >>= amount
    return i

def sign_extend(i: int, current: int, desired: int) -> int:
    sign = i & (1 << (current - 1))
    if not sign: return i
    return i | (((1 << desired) - 1) ^ ((1 << current) - 1))

# convert 32-bit to signed for comparison
def to_signed(value: int) -> int:
    value &= 0xffffffff
    if value & 0x80000000:
        return value - 0x100000000
    return value

# convert 12-bit to signed for comparison
def to_signed_immediate(value: int) -> int:
    value &= 0xfff
    if value & 0x800:
        value -= 0x1000
    return value & 0xffffffff


class Instruction(ABC):

    instruction: int

    @staticmethod
    def decode(instruction: int, cpu: CPU) -> "Instruction":
        opcode = instruction & 0b1111111
        opcodes: dict[int, Callable[[int, CPU], Instruction]] = {
            0b011_0011: R_type,
            0b001_0011: I_type,
            0b000_0011: I_type
        }
        if opcode in opcodes:
            return opcodes[opcode](instruction, cpu)
        raise InvalidInstructionError(instruction)

    @abstractmethod
    def execute(self):
        ...


class InvalidInstructionError(Exception):
    def __init__(self, instruction: int | None = None) -> None:
        self.instruction = instruction
        if instruction:
            super().__init__("Invalid instruction " + format(instruction, "032b"))
        else:
            super().__init__("Invalid instruction")


class R_type(Instruction):

    def __init__(self, instruction: int, cpu: CPU):
        self.instruction = instruction
        exts = extract_bit_ranges(instruction,
            [
                (31, 25),
                (24, 20),
                (19, 15),
                (14, 12),
                (11, 7),
                (6, 0)
            ]
        )
        self.funct7 = exts[0]
        self.rs2 = exts[1]
        self.rs1 = exts[2]
        self.funct3 = exts[3]
        self.rd = exts[4]
        self.opcode = exts[5]

        self.cpu = cpu
    
    def execute(self):
        cpu = self.cpu
        rs1 = self.rs1
        rs2 = self.rs2
        rd = self.rd
        if self.funct7 == 0b010_0000:
            if self.funct3 == 0:        # subtract
                cpu.R.write(rd, cpu.R.read(rs1) - cpu.R.read(rs2))
            elif self.funct3 == 0b101:  # right shift sign extend
                cpu.R.write(rd, rse(cpu.R.read(rs1), cpu.R.read(rs2)))
            else:
                raise InvalidInstructionError(self.instruction)
        elif self.funct7 == 0:
            if self.funct3 == 0b000:
                cpu.R.write(rd, cpu.R.read(rs1) + cpu.R.read(rs2))
            elif self.funct3 == 0b111:
                cpu.R.write(rd, cpu.R.read(rs1) & cpu.R.read(rs2))
            elif self.funct3 == 0b110:
                cpu.R.write(rd, cpu.R.read(rs1) | cpu.R.read(rs2))
            elif self.funct3 == 0b100:
                cpu.R.write(rd, cpu.R.read(rs1) ^ cpu.R.read(rs2))
            elif self.funct3 == 0b001:
                cpu.R.write(rd, cpu.R.read(rs1) << (cpu.R.read(rs2) & 0x1f))
            elif self.funct3 == 0b101:
                cpu.R.write(rd, rze(cpu.R.read(rs1), cpu.R.read(rs2)))
            elif self.funct3 == 0b010:  # signed
                cpu.R.write(rd,  1 * (to_signed(cpu.R.read(rs1)) < to_signed(cpu.R.read(rs2))))
            elif self.funct3 == 0b011:  # unsigned
                cpu.R.write(rd, 1 * ((cpu.R.read(rs1) & 0xffffffff) < (cpu.R.read(rs2) & 0xffffffff)))
        else:
            raise InvalidInstructionError(self.instruction)
        cpu.pc += 4


class I_type(Instruction):

    def __init__(self, instruction: int, cpu: CPU):
        self.instruction = instruction
        exts = extract_bit_ranges(instruction,
            [
                (31, 20),
                (19, 15),
                (14, 12),
                (11, 7),
                (6, 0)
            ]
        )
        self.imm = exts[0]
        self.rs1 = exts[1]
        self.funct3 = exts[2]
        self.rd = exts[3]
        self.opcode = exts[4]

        self.cpu = cpu

    def execute(self):
        opcodes: dict[int, Callable[[], None]] = {
            0b001_0011: self.arithmetic,
            0b000_0011: self.memory,
        }
        if self.opcode in opcodes:
            opcodes[self.opcode]()
        else:
            raise InvalidInstructionError(self.instruction)
    
    def arithmetic(self):
        cpu = self.cpu
        rs1 = self.rs1
        imm = to_signed_immediate(self.imm)
        rd = self.rd
        funct7 = (self.instruction >> 25) & 0b111_1111
        if self.funct3 == 0b000:
            cpu.R.write(rd, cpu.R.read(rs1) + imm)
        elif self.funct3 == 0b111:
            cpu.R.write(rd, cpu.R.read(rs1) & imm)
        elif self.funct3 == 0b110:
            cpu.R.write(rd, cpu.R.read(rs1) | imm)
        elif self.funct3 == 0b100:
            cpu.R.write(rd, cpu.R.read(rs1) ^ imm)
        elif self.funct3 == 0b010:  # signed
            cpu.R.write(rd,  1 * (to_signed(cpu.R.read(rs1)) < to_signed(imm)))
        elif self.funct3 == 0b011:  # unsigned
                cpu.R.write(rd, 1 * ((cpu.R.read(rs1) & 0xffffffff) < (imm & 0xffffffff)))
        elif self.funct3 == 0b001:
            cpu.R.write(rd, cpu.R.read(rs1) << (imm & 0x1f))
        elif self.funct3 == 0b101:
            if funct7 == 0:             # zero extend
                cpu.R.write(rd, rze(cpu.R.read(rs1), imm))
            elif funct7 == 0b010_0000:  # sign extend
                cpu.R.write(rd, rse(cpu.R.read(rs1), imm))
            else:
                raise InvalidInstructionError(self.instruction)
        else:
            raise InvalidInstructionError(self.instruction)
        cpu.pc += 4

    def memory(self):
        cpu = self.cpu
        rs1 = cpu.R.read(self.rs1)
        imm = to_signed_immediate(self.imm)
        rd = self.rd
        if self.funct3 == 0b000:
            v = (cpu.data.read(rs1 + imm, 0b1000))
            cpu.R.write(
                rd,
                sign_extend(v, 8, 32)
            )
        elif self.funct3 == 0b100:
            v = (cpu.data.read(rs1 + imm, 0b1000))
            cpu.R.write(
                rd,
                v   # no sign extend, so zero extend
            )
        elif self.funct3 == 0b001:
            v = (cpu.data.read(rs1 + imm, 0b1100))
            cpu.R.write(
                rd,
                sign_extend(v, 16, 32)
            )
        elif self.funct3 == 0b101:
            v = (cpu.data.read(rs1 + imm, 0b1100))
            cpu.R.write(
                rd,
                v   # no sign extend, so zero extend
            )
        elif self.funct3 == 0b010:
            v = (cpu.data.read(rs1 + imm, 0b1111))
            cpu.R.write(
                rd,
                v
            )
        else:
            raise InvalidInstructionError(self.instruction)
        cpu.pc += 4


if __name__ == "__main__":
    cpu = CPU()

    # test program
    cpu.R.write(1, 5)
    # addi 2, 1, 5
    cpu.ins.write(0, 0b001100000101_00001_001_00010_0010011)

    cpu.start()
        
    # assert(cpu.R.read(2) == 10 & cpu.R.mask)
    assert to_signed_immediate(0b000000000000) == 0
    assert to_signed_immediate(0b100000000000) == 0xfffff800
    print("Success!")