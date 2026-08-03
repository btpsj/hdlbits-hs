module Hdlbits.Circuits.CombinationalLogic.BasicGates.PopCount3 where

import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude

topEntity ::
  "in" ::: BitVector 3 ->
  "out" ::: BitVector 2
topEntity input = fromIntegral $ popCount input
{-# OPAQUE topEntity #-}

makeTopEntityWithName 'topEntity "top_module"
