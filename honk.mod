module goosedit
honk 0.7

dir gpu {
    allow c
}

dir x11 {
    allow c
}

link vulkan
link xcb
link xkbcommon
link xkbcommon-x11
