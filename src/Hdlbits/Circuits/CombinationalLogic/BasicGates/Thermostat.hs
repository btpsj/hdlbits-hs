module Hdlbits.Circuits.CombinationalLogic.BasicGates.Thermostat where

import Clash.Annotations.TH (makeTopEntityWithName)
import Clash.Prelude

topEntity ::
  "too_cold" ::: Bit ->
  "too_hot" ::: Bit ->
  "mode" ::: Bit ->
  "fan_on" ::: Bit ->
  ( "heater" ::: Bit,
    "aircon" ::: Bit,
    "fan" ::: Bit
  )
topEntity tooCold tooHot mode fanOn = (heater, aircon, fan)
  where
    heater = tooCold .&. mode;
    aircon = tooHot .&. complement mode
    fan = heater .|. aircon .|. fanOn
{-# OPAQUE topEntity #-}

makeTopEntityWithName 'topEntity "top_module"
