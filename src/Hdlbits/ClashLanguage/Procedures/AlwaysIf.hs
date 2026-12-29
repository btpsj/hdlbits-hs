module Hdlbits.ClashLanguage.Procedures.AlwaysIf where

import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude


condition :: Bool -> Bool -> Bool -> Bool -> Bool
condition a b selB1 selB2 = if selB1 && selB2 then b else a


topEntity ::
  "a" ::: Bool ->
  "b" ::: Bool ->
  "sel_b1" ::: Bool ->
  "sel_b2" ::: Bool ->
  ( "out_assign" ::: Bool,
    "out_alwaysblock" ::: Signal System Bool
  )
topEntity a b selB1 selB2 = (outAssign, outAlwaysBlock)
  where
    outAssign = condition a b selB1 selB2
    outAlwaysBlock = pure (condition a b selB1 selB2)
{-# OPAQUE topEntity #-}

makeTopEntityWithName 'topEntity "top_module"
