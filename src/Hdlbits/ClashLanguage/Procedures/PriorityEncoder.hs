module Hdlbits.ClashLanguage.Procedures.AlwaysBlockCombinational where

-- Mild attempt so thats why its more complicated with Signal,
-- but Clash will see the code and won't compile to a always @(*)

import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude

topEntity ::
  "a" ::: Signal System Bool ->
  "b" ::: Signal System Bool ->
  ( "out_assign" ::: Signal System Bool,
    "out_alwaysblock" ::: Signal System Bool
  )
topEntity a b = (outAssign, outAlwaysBlock)
  where
    outAssign = liftA2 (&&) a b
    outAlwaysBlock = liftA2 andCase a b
    andCase x y = case (x, y) of
      (True, True) -> True
      _ -> False
{-# OPAQUE topEntity #-}

makeTopEntityWithName 'topEntity "top_module"
