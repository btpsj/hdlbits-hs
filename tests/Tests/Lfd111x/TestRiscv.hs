module Tests.Lfd111x.TestRiscv where

import Prelude

import Test.Tasty
import Test.Tasty.TH
import Test.Tasty.Hedgehog

import qualified Clash.Prelude as C
import qualified Hedgehog as H

import Lfd111x.Riscv (imem')

prop_readsNop :: H.Property
prop_readsNop = H.withTests 1 $ H.property $ do
  let simOut = C.sampleN 1 (imem' @C.System "tests/data/lfd111x/nop.bin" (pure 0))
  simOut H.=== [0x00000013]


riscvTests :: TestTree
riscvTests = $(testGroupGenerator)
