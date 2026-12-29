import Prelude

import Test.Tasty

import qualified Tests.Example.Project
import qualified Tests.Lfd111x.TestRiscv

main :: IO ()
main = defaultMain $ testGroup "."
  [ Tests.Example.Project.accumTests
  , Tests.Lfd111x.TestRiscv.riscvTests
  ]
