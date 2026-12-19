{ pkgs ? import <nixpkgs> {} }:
pkgs.mkShell { packages = [ pkgs.luanti pkgs.gnumake pkgs.git ]; }
