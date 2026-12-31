module goosedit
honk 0.7

dir files {
    allow c
}

dir gpu {
    allow c
}

dir window {
    allow c
}

link vulkan {
    os linux
}

link xcb {
    os linux
}

link xkbcommon {
    os linux
}

link xkbcommon-x11 {
    os linux
}

link vulkan-1 {
    os windows
}

link user32 {
    os windows
}

link shell32 {
    os windows
}
