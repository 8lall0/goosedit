module goosedit
honk 0.7

dir gpu {
    allow c
}

dir window {
    allow c
}

dir files {
    allow c
}

link vulkan-1
link user32
link shell32
