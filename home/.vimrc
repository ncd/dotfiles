" ~/.vimrc — managed by dotfiles
set nocompatible
filetype off
if filereadable(expand("~/.vimrc.bundles"))
  source ~/.vimrc.bundles
endif
filetype plugin indent on
syntax on

set encoding=utf-8
set splitbelow splitright
set autoindent smartindent
set expandtab tabstop=2 shiftwidth=2 softtabstop=2
set ruler showcmd laststatus=2
set incsearch hlsearch ignorecase smartcase
set autowrite autoread hidden
set backspace=indent,eol,start
set cursorline number relativenumber numberwidth=4
set scrolloff=5 signcolumn=yes updatetime=300
set undofile undodir=~/.vim/undo//
set clipboard^=unnamed,unnamedplus
set background=dark
silent! colorscheme gruvbox

let g:mapleader = "\<Space>"
let g:maplocalleader = ","

" which-key
nnoremap <silent> <leader> :WhichKey '<Space>'<CR>
nnoremap <silent> <localleader> :WhichKey ','<CR>

" NERDTree
noremap <C-d> :NERDTreeToggle<CR>
nnoremap <leader>F :NERDTreeFind<CR>
let NERDTreeShowHidden = 1
let g:NERDTreeMinimalUI = v:true

" fzf
noremap ` :Files<CR>
noremap ; :Buffers<CR>
nnoremap <leader>/ :Rg<CR>

nnoremap <silent> <Esc><Esc> :nohlsearch<CR>
autocmd FileType yaml,json setlocal shiftwidth=2 tabstop=2
