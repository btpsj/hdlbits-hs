module Hdlbits.Circuits.CombinationalLogic.BasicGates.RingOrVibrate where

import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude

topEntity ::
  "ring" ::: Bit ->
  "vibrate_mode" ::: Bit ->
  ( "ringer" ::: Bit,
    "motor" ::: Bit
  )
topEntity ring vibrateMode = (ringer, motor)
  where
    ringer = boolToBit $ ringer' (bitToBool ring) (bitToBool vibrateMode)
    ringer' True False = True
    ringer' _ _ = False

    motor = boolToBit $ motor' (bitToBool ring) (bitToBool vibrateMode)
    motor' True True = True
    motor' _ _ = False
{-# OPAQUE topEntity #-}

makeTopEntityWithName 'topEntity "top_module"
