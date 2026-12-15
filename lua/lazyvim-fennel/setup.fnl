(local config (vim.fn.stdpath :config))
(local root (.. config "/lua/"))
(local package-file (. (vim.api.nvim_get_runtime_file "lua/lazyvim-fennel/init.lua" false) 1))
(local package-root (vim.fs.dirname (vim.fs.dirname (vim.fs.dirname package-file))))
(local runtime-paths [package-root])

(fn scan []
  (local policy (or vim.g.lazyvim_fennel_duplicate_modules :error))
  (assert (or (= policy :error) (= policy :lua) (= policy :fnl))
          "lazyvim_fennel_duplicate_modules must be error, lua, or fnl")
  (local modules {})
  (local preferred {})
  (local specs [])
  (each [file kind (vim.fs.dir root {:depth math.huge})]
    (local (stem lang) (: file :match "^(.*)%.(lua)$"))
    (local (stem lang) (if stem (values stem lang) (: file :match "^(.*)%.(fnl)$")))
    (when (and stem (= kind :file))
      (local name (: (: stem :gsub "/init$" "") :gsub "/" "."))
      (local pair (or (. modules name) {}))
      (tset modules name pair)
      (local duplicate (. pair lang))
      (assert (not duplicate) (.. "Duplicate module " name ": " (tostring duplicate) " and " file))
      (tset pair lang file)))
  (each [name pair (pairs modules)]
    (when (and pair.lua pair.fnl)
      (assert (not= policy :error) (.. "Duplicate module " name ": " pair.lua " and " pair.fnl))
      (tset preferred name (. pair policy)))
    (when (: name :match "^plugins%.") (table.insert specs name)))
  (table.sort specs)
  (values specs preferred))

(fn prefer-modules [preferred destination]
  (when (next preferred)
    ;; Lazy can install a cache searcher in slot two. Resolve explicit choices first.
    (table.insert package.loaders 1
      (fn [name]
        (local file (. preferred name))
        (when file
          (local path (if (: file :match "%.fnl$")
                          (.. destination "/lua/" (: file :gsub "%.fnl$" ".lua"))
                          (.. root file)))
          (assert (loadfile path)))))))

(var discover-specs nil)

(fn initialize []
  (when (not discover-specs)
    (local (specs preferred) (scan))
    (local context ((. (require :hotpot.api) :context) config))
    (local destination (context.locate :destination))
    (table.insert runtime-paths destination)
    (prefer-modules preferred destination)
    (set discover-specs
      (fn []
        (local plugins [])
        (each [_ name (ipairs specs)]
          (tset package.loaded name nil)
          (table.insert plugins (require name)))
        plugins))))

(fn prepare []
  (initialize)
  ;; LazyVim imports its defaults before the starter imports "plugins".
  ;; Supply that module from our runtime and include both languages once.
  (vim.api.nvim_create_autocmd :User
    {:pattern :LazyVimOptionsDefaults :once true
     :callback (fn []
                 (each [_ path (ipairs runtime-paths)]
                   (when (not (vim.tbl_contains (: vim.opt.rtp :get) path))
                     (: vim.opt.rtp :append path)))
                 (: vim.opt.rtp :prepend (.. package-root "/starter"))
                 ;; Refresh the cached search order before the next spec import.
                 (vim.loader.find :plugins {:all true})
                 nil)}))

(prepare)
discover-specs
