#!/usr/bin/perl
use v5.36;
use FindBin;
use lib "$FindBin::RealBin/lib";
use DeskTape::Window;
use Tk;

my $window = DeskTape::Window->new;
MainLoop;
