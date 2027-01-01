*! version 0.9.0
* Checks a frame() option before any work is done.
program define _tx_frame
    version 17.0
    syntax [name(name=frame)] [, REPLACE]
    if "`frame'" == "" exit
    if "`frame'" == c(frame) {
        display as error "frame() cannot be the current frame"
        exit 198
    }
    capture confirm frame `frame'
    if !_rc & "`replace'" == "" {
        display as error "frame `frame' already exists; use replace"
        exit 110
    }
end
