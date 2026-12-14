(local config (vim.fn.stdpath :config))
(local root (.. config "/lua/"))
(local cache (.. (vim.fn.stdpath :cache) "/thyme"))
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
  (local hashes [])
  (each [file kind (vim.fs.dir root {:depth math.huge})]
    (local stem (or (: file :match "^(.*)%.lua$") (: file :match "^(.*)%.fnl$")))
    (when (and stem (= kind :file))
      (local key (: (: stem :gsub "/init$" "") :gsub "/" "."))
      (local other (. modules key))
      (assert (not other) (.. "Duplicate module " key ": " (tostring other) " and " file))
      (tset modules key file)
      (when (: key :match "^plugins%.") (table.insert specs key))
      (local bytes (table.concat (vim.fn.readfile (.. root file) :b) "\n"))
      (table.insert hashes (.. file (vim.fn.sha256 bytes)))))
  (table.sort specs)
  (table.sort hashes)
  (values modules specs hashes))

;; Lua searchers can find compiled modules before Thyme sees external edits.
(fn refresh-cache [hashes]
  (local stamp (.. cache "/sources"))
  (when (or (= 0 (vim.fn.filereadable stamp))
            (not (vim.deep_equal hashes (vim.fn.readfile stamp))))
    (local compiled (.. cache "/compiled"))
    (when (vim.uv.fs_stat compiled)
      (assert (= 0 (vim.fn.delete compiled :rf)) "Cannot clear Thyme cache"))
    (vim.fn.mkdir cache :p)
    (assert (= 0 (vim.fn.writefile hashes stamp)) "Cannot save Thyme source list")))

(fn setup-thyme [hashes]
  (local compiled (.. cache "/compiled"))
  (table.insert runtime-paths compiled)
  (table.insert runtime-paths (. (vim.pack.get [:nvim-thyme]) 1 :path))
  (refresh-cache hashes)
  (local thyme (require :thyme))
  (table.insert package.loaders thyme.loader)
  (thyme.setup))

(fn lazyvim-hooks [modules]
  (each [_ key (ipairs [:options :autocmds :keymaps])]
    (local name (.. "config." key))
    (when (: (or (. modules name) "") :match "%.fnl$")
      (vim.api.nvim_create_autocmd :User
        {:pattern (.. "LazyVim" (: key :gsub "^." string.upper) "Defaults")
         :callback (fn [] (require name) nil)}))))

(var discover-specs nil)

(fn initialize [opts]
  (when (not discover-specs)
    (local (modules specs hashes) (scan))
    (setup-thyme hashes)
    (when (not= false (?. opts :lazyvim)) (lazyvim-hooks modules))
    (set discover-specs
      (fn []
        (local plugins [])
        (each [_ name (ipairs specs)]
          (tset package.loaded name nil)
          (table.insert plugins (require name)))
        plugins))))

(fn prepare []
  (initialize {})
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

(fn setup [opts]
  (initialize opts)
  (bootstrap-lazy)
  (local settings (require :config.lazy))
  (assert (and (= :table (type settings)) (vim.islist settings.spec))
          "config.lazy must return lazy.nvim options with a spec list")
  (local lazy-opts (vim.tbl_deep_extend :force {} settings
                    {:performance {:reset_packpath false :rtp {:reset false}}}))
  (table.insert lazy-opts.spec {:name :personal :import discover-specs})
  ((. (require :lazy) :setup) lazy-opts))

{: setup : prepare : specs}
