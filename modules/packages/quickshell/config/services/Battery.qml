pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: battery

    readonly property int lowThreshold: 25

    function percent(dev) {
        if (!dev) return 0
        const raw = Number(dev.percentage)
        if (!isFinite(raw) || raw < 0) return 0
        const pct = raw <= 1.0 ? raw * 100 : raw
        return Math.max(0, Math.min(100, Math.round(pct)))
    }

    function isCharging(dev) {
        if (!dev) return false
        return dev.state === UPowerDeviceState.Charging
            || dev.state === UPowerDeviceState.PendingCharge
    }

    function isCritical(dev) {
        return !!dev && !isCharging(dev) && percent(dev) <= 15
    }

    function isLow(dev) {
        return !!dev && !isCharging(dev) && percent(dev) <= lowThreshold
    }

    function typeLabel(type) {
        if (type === UPowerDeviceType.Mouse) return "Mouse"
        if (type === UPowerDeviceType.Keyboard) return "Keyboard"
        if (type === UPowerDeviceType.GamingInput) return "Controller"
        if (type === UPowerDeviceType.Headset) return "Headset"
        if (type === UPowerDeviceType.Headphones) return "Headphones"
        if (type === UPowerDeviceType.Touchpad) return "Touchpad"
        if (type === UPowerDeviceType.Tablet) return "Tablet"
        if (type === UPowerDeviceType.Phone) return "Phone"
        return "Peripheral"
    }

    function label(dev) {
        if (!dev) return "Peripheral"
        const m = (dev.model || "").trim()
        return m.length > 0 ? m : typeLabel(dev.type)
    }

    function deviceSymbol(dev) {
        if (!dev) return "battery_std"
        const t = dev.type
        if (t === UPowerDeviceType.Mouse) return "mouse"
        if (t === UPowerDeviceType.Keyboard) return "keyboard"
        if (t === UPowerDeviceType.GamingInput) return "sports_esports"
        if (t === UPowerDeviceType.Headset) return "headset_mic"
        if (t === UPowerDeviceType.Headphones) return "headphones"
        if (t === UPowerDeviceType.Touchpad) return "touch_app"
        if (t === UPowerDeviceType.Tablet) return "tablet"
        if (t === UPowerDeviceType.Phone) return "smartphone"
        return "battery_std"
    }

    function batterySymbol(dev) {
        if (!dev) return "battery_unknown"
        if (isCharging(dev)) return "battery_charging_full"
        const p = percent(dev)
        if (p <= 15) return "battery_alert"
        if (p <= 35) return "battery_2_bar"
        if (p <= 65) return "battery_4_bar"
        if (p <= 90) return "battery_6_bar"
        return "battery_full"
    }

    readonly property var peripherals: {
        const list = (UPower.devices?.values ?? []).filter(d => {
            if (!d) return false
            if (d.type === UPowerDeviceType.LinePower) return false
            if (d.type === UPowerDeviceType.Unknown) return false
            if (d.type === UPowerDeviceType.Battery) return false
            return d.percentage > 0
                || d.state === UPowerDeviceState.Charging
                || d.state === UPowerDeviceState.PendingCharge
                || d.state === UPowerDeviceState.Empty
        })
        return list.slice().sort((a, b) => percent(a) - percent(b))
    }

    readonly property var lowPeripherals: peripherals.filter(d => isLow(d))
    readonly property var lowestPeripheral: lowPeripherals[0] ?? peripherals[0] ?? null
    readonly property bool hasPeripherals: peripherals.length > 0
    readonly property bool hasLowPeripheral: lowPeripherals.length > 0

    readonly property string lowTooltip: {
        const items = lowPeripherals.length > 0 ? lowPeripherals : peripherals
        if (items.length === 0) return ""
        return items.map(d => label(d) + ": " + percent(d) + "%" + (isCharging(d) ? " (charging)" : "")).join(" · ")
    }
}
