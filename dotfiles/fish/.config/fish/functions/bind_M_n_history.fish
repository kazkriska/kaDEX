function bind_M_n_history --description 'Bind Alt+1..9 to recall the nth most recent history command'
    for i in (seq 9)
        set -l cmd "if test (count \$history) -ge $i; commandline -r \$history[$i]; end"
        if contains fish_vi_key_bindings $fish_key_bindings
            bind -M default \e$i "$cmd"
            bind -M insert \e$i "$cmd"
        else
            bind \e$i "$cmd"
        end
    end
end
