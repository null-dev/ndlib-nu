export module tmp {
}

module adopt {
    # TODO: Fix race conditions
    
    # "Adopt" a file, this will cause the file to be deleted
    # soon after this process exits. Alternatively, use
    # --pid to have another process "adopt" the file.
    def adopt-file [file: path] {
        
    }
}
