/*
 * SSDT-TPDX v6 - Huawei MateBook D16 2024 (MCLG-X), I2C-HID Touchpad
 *
 * Die DSDT dieses Geraets waehlt das Touchpad zur Laufzeit (TPDT) und legt Adresse/HID selbst fest:
 *   0x08 ELAN260B @0x15 | 0x09 GXTP7863 @0x5D | 0x0A FTCS1000 @0x38 | 0x0B S9801 @0x15 | 0x0C BLTP7840 @0x2C
 * Das native Geraet \_SB.PC00.TPD0 steht aber NICHT unter I2C0, deshalb sieht VoodooI2C es nicht.
 * Diese Bruecke legt TPDX unter I2C0 an und reicht _STA/_CRS/_DSM unveraendert an TPD0 durch
 * (keine festverdrahtete Adresse mehr).
 */
DefinitionBlock ("", "SSDT", 2, "HACK", "TPDX", 0x00000006)
{
    External (_SB_.PC00.I2C0, DeviceObj)
    External (_SB_.PC00.TPD0, DeviceObj)
    External (_SB_.PC00.TPD0._INI, MethodObj)    // 0 Arguments
    External (_SB_.PC00.TPD0._STA, MethodObj)    // 0 Arguments
    External (_SB_.PC00.TPD0._CRS, MethodObj)    // 0 Arguments
    External (_SB_.PC00.TPD0._DSM, MethodObj)    // 4 Arguments

    Scope (_SB.PC00.I2C0)
    {
        Device (TPDX)
        {
            Name (_HID, "PNP0C50")
            Name (_CID, "PNP0C50")
            Name (_UID, One)
            Name (_S0W, 0x03)
            Name (INID, Zero)

            Method (_STA, 0, NotSerialized)
            {
                If (_OSI ("Darwin"))
                {
                    Return (\_SB.PC00.TPD0._STA ())
                }

                Return (Zero)
            }

            Method (_CRS, 0, Serialized)
            {
                If ((INID == Zero))
                {
                    INID = One
                    \_SB.PC00.TPD0._INI ()
                }

                Return (\_SB.PC00.TPD0._CRS ())
            }

            Method (_DSM, 4, Serialized)
            {
                Return (\_SB.PC00.TPD0._DSM (Arg0, Arg1, Arg2, Arg3))
            }
        }
    }
}
