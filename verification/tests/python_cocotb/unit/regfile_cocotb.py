import cocotb
from typing import TYPE_CHECKING, Any

if TYPE_CHECKING:  
    from copra_stubs import Cpu as DUT
    from copra_stubs import *
else:  
    DUT = Any

@cocotb.test()
async def random_tests(dut: DUT):
    cocotb.log.info(str(dut))