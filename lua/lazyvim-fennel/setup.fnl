(local config (vim.fn.stdpath :config))
(local root (.. config "/lua/"))
(local cache (.. (vim.fn.stdpath :cache) "/thyme"))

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

(fn setup-thyme []
  (local cfg (.. config "/.nvim-thyme.fnl"))
  (when (and (= 1 (vim.fn.filereadable cfg))
             (vim.deep_equal (vim.fn.readfile cfg) ["{:fnl-dir :lua}"]))
    (assert (vim.secure.trust {:action :allow :path cfg})))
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

(fn setup [opts]
  (local (modules specs hashes) (scan))
  (refresh-cache hashes)
  (setup-thyme)
  (bootstrap-lazy)
  (when (not= false (?. opts :lazyvim)) (lazyvim-hooks modules))
  (fn discover []
    (local plugins [])
    (each [_ name (ipairs specs)]
      (tset package.loaded name nil)
      (table.insert plugins (require name)))
    plugins)
  (local settings (require :config.lazy))
  (assert (and (= :table (type settings)) (vim.islist settings.spec))
          "config.lazy must return lazy.nvim options with a spec list")
  (local lazy-opts (vim.tbl_deep_extend :force {} settings
                    {:performance {:reset_packpath false :rtp {:reset false}}}))
  (table.insert lazy-opts.spec {:name :personal :import discover})
  ((. (require :lazy) :setup) lazy-opts))

{: setup}
