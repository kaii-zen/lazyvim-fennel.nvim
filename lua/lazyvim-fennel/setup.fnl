(local config (vim.fn.stdpath :config))
(local root (.. config "/lua/"))
(local package-file (. (vim.api.nvim_get_runtime_file "lua/lazyvim-fennel/init.lua" false) 1))
(local package-root (vim.fs.dirname (vim.fs.dirname (vim.fs.dirname package-file))))
(local runtime-paths [package-root])

(fn run [args]
  (local result (: (vim.system args) :wait))
  (assert (= result.code 0) result.stderr))

;; lazy.nvim owns its own checkout after the first install.
(fn bootstrap-lazy []
  (local path (.. (vim.fn.stdpath :data) "/lazy/lazy.nvim"))
  (when (not (vim.uv.fs_stat path))
    (local lock (.. config "/lazy-lock.json"))
    (local pin (and (= 1 (vim.fn.filereadable lock))
                    (. (vim.json.decode (table.concat (vim.fn.readfile lock))) :lazy.nvim)))
    (run [:git :clone "--filter=blob:none" "https://github.com/folke/lazy.nvim" path])
    (when pin (run [:git "-C" path :checkout pin.commit])))
  (: vim.opt.rtp :prepend path))

(fn scan []
  (local modules {})
  (local specs [])
  (each [file kind (vim.fs.dir root {:depth math.huge})]
    (local stem (or (: file :match "^(.*)%.lua$") (: file :match "^(.*)%.fnl$")))
    (when (and stem (= kind :file))
      (local key (: (: stem :gsub "/init$" "") :gsub "/" "."))
      (local other (. modules key))
      (assert (not other) (.. "Duplicate module " key ": " (tostring other) " and " file))
      (tset modules key file)
      (when (: key :match "^plugins%.") (table.insert specs key))))
  (table.sort specs)
  specs)

(var discover-specs nil)

(fn initialize []
  (when (not discover-specs)
    (local specs (scan))
    (local context ((. (require :hotpot.api) :context) config))
    (table.insert runtime-paths (context.locate :destination))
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

(fn specs []
  [{:name :lazyvim-fennel.specs :import discover-specs}])

(fn setup []
  (initialize)
  (bootstrap-lazy)
  (local settings (require :config.lazy))
  (assert (and (= :table (type settings)) (vim.islist settings.spec))
          "config.lazy must return lazy.nvim options with a spec list")
  (local lazy-opts (vim.tbl_deep_extend :force {} settings
                    {:performance {:reset_packpath false :rtp {:reset false}}}))
  (table.insert lazy-opts.spec {:name :personal :import discover-specs})
  ((. (require :lazy) :setup) lazy-opts))

{: setup : prepare : specs}
