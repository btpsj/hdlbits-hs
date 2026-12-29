module Lfd111x.Riscv where

-- import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude
import Data.Maybe (fromMaybe)
import qualified Data.Text.IO as T

pc ::
  (HiddenClockResetEnable dom) =>
  Signal dom Bool ->
  Signal dom (Maybe (Unsigned 32)) ->
  Signal dom (Unsigned 32)
pc rst offset = nextPc
  where
    incr = fromMaybe 4 <$> offset
    nextPc = register 0 (mux rst 0 (nextPc + incr))

imem :: Signal dom (Unsigned 32) -> Signal dom (BitVector 32)
imem = imem' "memory.bin"

imem' :: FilePath -> Signal dom (Unsigned 32) -> Signal dom (BitVector 32)
imem' filepath addr = rv32Rom . toIndex <$> addr
  where
    -- 2 ^ 9 = 512
    -- Convert PC into index // 4 == >>2
    toIndex :: Unsigned 32 -> Unsigned 9
    toIndex = unpack . slice d10 d2
    rv32Rom = asyncRomFile d512 filepath

data BranchOp
  = Equal
  | NotEqual
  | LessThan
  | GreaterThanEqual
  | LessThanUnsigned
  | GreaterThanEqualUnsigned
  deriving (Show, Eq, Generic, NFDataX)

data Instr
  = BranchInstr BranchOp FstReg SndReg ImmediateValue
  | Addi DestReg FstReg ImmediateValue
  | Add DestReg FstReg SndReg
  | Nop
  deriving (Show, Eq, Generic, NFDataX)

data InstrType = Register | Immediate | Store | Branch | Upper | Jump
  deriving (Show, Eq, Generic, NFDataX)

newtype Func = Func (BitVector 3)
  deriving (Show, Eq, Generic, NFDataX)

newtype DestReg = DestReg (BitVector 5)
  deriving (Show, Eq, Generic, NFDataX)

newtype FstReg = FstReg (BitVector 5)
  deriving (Show, Eq, Generic, NFDataX)

newtype SndReg = SndReg (BitVector 5)
  deriving (Show, Eq, Generic, NFDataX)

data InstrFields
  = RegFields Func DestReg FstReg SndReg
  | ImmFields Func DestReg FstReg ImmediateValue
  | StoreFields Func FstReg SndReg ImmediateValue
  | BranchFields Func FstReg SndReg ImmediateValue
  | UpperFields DestReg ImmediateValue
  | JumpFields DestReg
  deriving (Show, Eq, Generic, NFDataX)

rd :: BitVector 32 -> DestReg
rd = DestReg . slice d11 d7

rs1 :: BitVector 32 -> FstReg
rs1 = FstReg . slice d19 d15

rs2 :: BitVector 32 -> SndReg
rs2 = SndReg . slice d24 d20

funct3 :: BitVector 32 -> Func
funct3 = Func . slice d14 d12

decodeFields :: InstrType -> BitVector 32 -> InstrFields
decodeFields Register instr = RegFields (funct3 instr) (rd instr) (rs1 instr) (rs2 instr)
decodeFields Immediate instr = ImmFields (funct3 instr) (rd instr) (rs1 instr) (decodeImmediate Immediate instr)
decodeFields Store instr = StoreFields (funct3 instr) (rs1 instr) (rs2 instr) (decodeImmediate Store instr)
decodeFields Branch instr = BranchFields (funct3 instr) (rs1 instr) (rs2 instr) (decodeImmediate Branch instr)
decodeFields Upper instr = UpperFields (rd instr) (decodeImmediate Upper instr)
decodeFields Jump instr = JumpFields (rd instr)

newtype ImmediateValue = ImmediateValue (BitVector 32)
  deriving (Show, Eq, Generic, NFDataX)

decodeInstrType :: BitVector 32 -> InstrType
decodeInstrType instr =
  case opcode of
    0b00000 -> Immediate
    0b00001 -> Immediate
    0b00100 -> Immediate
    0b00101 -> Upper
    0b00110 -> Immediate
    0b01000 -> Store
    0b01001 -> Store
    0b01011 -> Register
    0b01100 -> Register
    0b01101 -> Upper
    0b01110 -> Register
    0b10100 -> Register
    0b11000 -> Branch
    0b11001 -> Immediate
    0b11011 -> Jump
    -- Could also make it immediate for NOP
    _ -> undefined
  where
    opcode = slice d6 d2 instr

decodeImmediate :: InstrType -> BitVector 32 -> ImmediateValue
decodeImmediate Immediate instr = ImmediateValue $ repeat31 instr ++# slice d30 d20 instr
decodeImmediate Store instr = ImmediateValue $ repeat31 instr ++# slice d30 d25 instr ++# slice d11 d7 instr
decodeImmediate Branch instr = ImmediateValue $ repeat31 instr ++# slice d7 d7 instr ++# slice d30 d25 instr ++# slice d11 d8 instr ++# (0 :: BitVector 1)
decodeImmediate Upper instr = ImmediateValue $ repeat31 instr ++# slice d30 d12 instr ++# (0 :: BitVector 12)
decodeImmediate Jump instr = ImmediateValue $ repeat31 instr ++# slice d19 d12 instr ++# slice d20 d20 instr ++# slice d30 d21 instr ++# (0 :: BitVector 1)
decodeImmediate _ _ = undefined

repeat31 :: (KnownNat n) => BitVector 32 -> BitVector n
repeat31 instr = pack . repeat $ instr ! (31 :: Index 32)

decodeInstr :: InstrFields -> Instr
decodeInstr (BranchFields (Func 0b000) fstReg sndReg imm) = BranchInstr Equal fstReg sndReg imm
decodeInstr (BranchFields (Func 0b001) fstReg sndReg imm) = BranchInstr NotEqual fstReg sndReg imm
decodeInstr (BranchFields (Func 0b100) fstReg sndReg imm) = BranchInstr LessThan fstReg sndReg imm
decodeInstr (BranchFields (Func 0b101) fstReg sndReg imm) = BranchInstr GreaterThanEqual fstReg sndReg imm
decodeInstr (BranchFields (Func 0b110) fstReg sndReg imm) = BranchInstr LessThanUnsigned fstReg sndReg imm
decodeInstr (BranchFields (Func 0b111) fstReg sndReg imm) = BranchInstr GreaterThanEqualUnsigned fstReg sndReg imm
decodeInstr (ImmFields (Func 0b000) dst fstReg imm) = Addi dst fstReg imm
decodeInstr (RegFields (Func 0b000) dst fstReg sndReg) = Add dst fstReg sndReg
decodeInstr _ = undefined

decode :: Signal dom (BitVector 32) -> Signal dom Instr
decode instr = instr'
  where
    instrType = decodeInstrType <$> instr
    fields = decodeFields <$> instrType <*> instr
    instr' = decodeInstr <$> fields

type Registers = Vec 32 (BitVector 32)

type ReadRegisters = (BitVector 32, BitVector 32)

indexRegisters :: Registers -> BitVector 5 -> BitVector 32
indexRegisters regs bv = regs !! bv

readRegisters' :: Registers -> Instr -> ReadRegisters
readRegisters' regs (BranchInstr _ (FstReg fst') (SndReg snd') _) = (indexRegisters regs fst', indexRegisters regs snd')
readRegisters' regs (Addi _ (FstReg fst') _) = (indexRegisters regs fst', 0)
readRegisters' regs (Add _ (FstReg fst') (SndReg snd')) = (indexRegisters regs fst', indexRegisters regs snd')
readRegisters' _ Nop = (0, 0)

readRegisters :: Signal dom Registers -> Signal dom Instr -> Signal dom ReadRegisters
readRegisters regs instr = readRegisters' <$> regs <*> instr

signed :: BitVector 32 -> Signed 32
signed = unpack

alu' :: Instr -> ReadRegisters -> BitVector 32
alu' (BranchInstr Equal _ _ (ImmediateValue imm)) (reg1, reg2) = if reg1 == reg2 then imm else 4
alu' (BranchInstr NotEqual _ _ (ImmediateValue imm)) (reg1, reg2) = if reg1 /= reg2 then imm else 4
alu' (BranchInstr LessThan _ _ (ImmediateValue imm)) (reg1, reg2) = if signed reg1 < signed reg2 then imm else 4
alu' (BranchInstr GreaterThanEqual _ _ (ImmediateValue imm)) (reg1, reg2) = if signed reg1 >= signed reg2 then imm else 4
alu' (BranchInstr LessThanUnsigned _ _ (ImmediateValue imm)) (reg1, reg2) = if reg1 < reg2 then imm else 4
alu' (BranchInstr GreaterThanEqualUnsigned _ _ (ImmediateValue imm)) (reg1, reg2) = if reg1 >= reg2 then imm else 4
alu' (Addi _ _ (ImmediateValue imm)) (reg1, _) = reg1 + imm
alu' (Add {}) (reg1, reg2) = reg1 + reg2
alu' Nop _ = 0

writeRegisters' ::
  Registers ->
  Instr ->
  BitVector 32 ->
  Registers
writeRegisters' regs (BranchInstr {}) _ = regs
writeRegisters' regs (Addi (DestReg dest) _ _) result = replace dest result regs
writeRegisters' regs (Add (DestReg dest) _ _) result = replace dest result regs
writeRegisters' regs Nop _ = regs

writeRegisters ::
  Signal dom Registers ->
  Signal dom Instr ->
  Signal dom (BitVector 32) ->
  Signal dom Registers
writeRegisters regs instr result = writeRegisters' <$> regs <*> instr <*> result

branchOffset :: Instr -> BitVector 32 -> Maybe (Unsigned 32)
branchOffset (BranchInstr {}) result = Just (unpack result)
branchOffset _ _ = Nothing

initialRegisters :: Registers
initialRegisters = iterateI (+ 1) 0

cpu :: (HiddenClockResetEnable dom) => FilePath -> Signal dom Registers
cpu filepath = traceVecSignal1 "x" riscvRegisters
  where
    nextPc = traceSignal1 "pc" $ pc (pure False) offset
    instr = traceSignal1 "instr" $ imem' filepath nextPc
    decoded = decode instr
    riscvRegisters = register initialRegisters nextRegisters
    readVals = readRegisters riscvRegisters decoded
    result = alu' <$> decoded <*> readVals
    nextRegisters = writeRegisters riscvRegisters decoded result
    offset = branchOffset <$> decoded <*> result

dumpCpu :: FilePath -> IO ()
dumpCpu filepath = do
  let out = exposeClockResetEnable (cpu filepath) systemClockGen systemResetGen enableGen
  vcd <- dumpVCD (0, 10) out ["pc", "instr", "x_1", "x_2", "x_3"]
  either error (T.writeFile "cpu.vcd") vcd

-- topEntity ::
--   "a" ::: Signal System Bool ->
--   "b" ::: Signal System Bool ->
--   ( "out_assign" ::: Signal System Bool,
--     "out_alwaysblock" ::: Signal System Bool
--   )
-- topEntity a b = (outAssign, outAlwaysBlock)
--   where
--     outAssign = liftA2 (&&) a b
--     outAlwaysBlock = liftA2 andCase a b
--     andCase x y = case (x, y) of
--       (True, True) -> True
--       _ -> False
-- {-# OPAQUE topEntity #-}

-- makeTopEntityWithName 'topEntity "top_module"
