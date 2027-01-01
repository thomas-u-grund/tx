*! version 0.9.0
*   tx drop name [name ...] | _all
program define tx_drop
    version 17.0
    syntax anything(name=names id="object name")
    if "`names'" == "_all" {
        foreach kind in tokens dtm emb stm clf {
            if `"$TX_DIR"' == "" continue
            local files : dir `"$TX_DIR"' files "*.`kind'", respectcase
            foreach f of local files {
                erase `"$TX_DIR/`f'"'
            }
        }
        if `"$TX_DIR"' != "" {
            local files : dir `"$TX_DIR"' files "*.prov", respectcase
            foreach f of local files {
                erase `"$TX_DIR/`f'"'
            }
        }
        exit
    }
    * check every name before erasing anything
    foreach name of local names {
        confirm name `name'
        local found 0
        foreach kind in tokens dtm emb stm clf {
            capture confirm file `"$TX_DIR/`name'.`kind'"'
            if !_rc & `"$TX_DIR"' != "" local found 1
        }
        if !`found' {
            display as error "object `name' not found"
            exit 111
        }
    }
    foreach name of local names {
        foreach kind in tokens dtm emb stm clf {
            capture erase `"$TX_DIR/`name'.`kind'"'
            capture erase `"$TX_DIR/`name'.`kind'.prov"'
        }
    }
end
