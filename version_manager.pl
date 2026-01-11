#!/usr/bin/perl

#############################################################################
#
# BACKSTORY
# ---------
# With ChronoLex, like much of the software that I write, I have versioning
# done automatically at the source code control level, and in the case of
# ChronoLex with git hooks. I chose to version ChronoLex with YYYYMMDD-hhmm
# style versioning (human visible) while mapping the Android versionCode
# directly to the underlying Unix time integer. In so doing, I unwittingly
# created a "year 2038 problem" for myself with the first Google Play Store
# release of ChronoLex.
#
# After discovering that problem, I solved it with this program (well, I now
# have everything in place and ready to solve it). In brief, I will draw a
# line in the sand (ANCHOR_EPOCH_SECS) at some point in the future and then,
# from that point forward, the Android versionCode will increment only once
# every 60 seconds instead of one-to-one with Unix time. The configuration
# comments below outline example dates for making that switch and how much
# "future time" each will buy. In short, with a little thinking it through,
# this turned out to be a fairly small problem.
#
# All of ChronoLex's build and validation code has been swung over to use this
# program and so this will be the only place that anything needs to change. I
# did not bother to write any "backwards compatability" into this because it's
# like not needed (validations prior to ANCHOR_EPOCH_SECS), but that will be
# easy enough to add later if needed.
#
# I decided to put this onto GitHub in hopes of maybe helping any other Google
# Play software authors that may have put themselves into a similar jam and
# need a way out.
#
# SOME RELATED READING
# --------------------
# Android Developers "Version your app" documentation
#  - https://developer.android.com/studio/publish/versioning
#  - "The greatest value Google Play allows for versionCode is 2100000000."
#
# ---------------------------------------------------------------------------
# Copyright(c) 2026, Lester Hightower
#
#############################################################################

use strict;
use warnings;
use Getopt::Long;
use POSIX qw(strftime floor);
use Time::Local;
use File::Basename;

# --- CONFIGURATION ---
# Today: 1/1 matches legacy raw Unix seconds (versionCode grows every second).
# Future:
#  - Set SECS_PER_INCREMENT to 60 for every 1-minute versionCode growth.
#  - Set ANCHOR_EPOCH_SECS to a recent but passed Unix epoch value.
#    Examples:
#    - 1775000000 == Tue 03/31/2026@19:33:20 (+618 years, runs out in 2644)
#    - 1800000000 == Fri 01/15/2027@03:00:00 (+571 years, runs out in 2597)
#    - 1900000000 == Sun 03/17/2030@13:46:40 (+380 years, runs out in 2410)
#    - 2000000000 == Tue 05/17/2033@23:33:20 (+190 years, runs out in 2223)
#    - 2050000000 == Sun 12/17/2034@15:26:40 (+100 years, runs out in 2130)
my $SECS_PER_INCREMENT = 1; # To be 60 in the future
my $ANCHOR_EPOCH_SECS = 1;

# --- COMMAND LINE OPTIONS ---
my %opts;
GetOptions(
    \%opts,
    "android",
    "windows|msix",
    "all",
    "time=i",

    # Getters (Single string output for shell scripts)
    "get-android-versioncode",
    "get-versionname",
    "get-msix-version",

    # Validation
    "chk-android-versioncode=i",
    "chk-versionname=s",
    "chk-msix-version=s",

    "versionname=s",
    "help|h",
) or die("Error in command line arguments\n");

if ($opts{help}) {
    print_help();
    exit 0;
}

my @chks = grep(m/^chk-/, keys(%opts));
if (scalar(@chks) > 0) {
  if (scalar(@chks) < 2) {
    print "ERROR: only one --chk-* option was given and at least two are required.\n";
    exit 1;
  }
  if (! defined $opts{'chk-versionname'}) {
    print "ERROR: --chk-versionname is required when validating versions.\n";
    exit 1;
  }
}

# --- LOGIC ---

sub print_help {
    my $app_name = basename($0);
    print <<EOF;
Usage: \$0 [options]

Centralized version manager for ChronoLex. Handles Android and Windows MSIX versioning.

Platform Flags:
  --android                      Display Android version metadata (Code and Name).
  --windows, --msix              Display Windows MSIX version metadata.
  --all                          Display all metadata for all platforms (Default).

Getters (Single-string output for shell scripts):
  --get-versionname              Print the software's versionName (YYYYMMDD-HHMM) only.
  --get-android-versioncode      Print the minute-aligned Android versionCode only.
  --get-msix-version             Print the MS Store-compliant MSIX version only.

Validation:
  --chk-versionname <%s>         The reference versionName (YYYYMMDD-HHMM) to validate against.
  --chk-android-versioncode <%d> Validate if this versionCode matches the name precisely.
  --chk-msix-version <%s>        Validate if this MSIX version matches the name mapping.

Global Options:
  --versionname <STR>            Specific namesake (YYYYMMDD-HHMM) to use for derivation.
  --time <%d>                    Override "now" with a specific Unix timestamp.
  --help, -h                     Show this help message.

Configuration:
  Anchor Logic:       Baseline: $ANCHOR_EPOCH_SECS, Seconds/Increment: $SECS_PER_INCREMENT
  Minute Alignment:   All outputs are aligned to the :00 second boundary of the target minute.

Examples:
  Creation:     $app_name --all
  Extraction:   CODE=\$( $app_name --get-android-versioncode )
  Validation:   $app_name --chk-versionname 20260111-0737 --chk-android-versioncode 1768135020
EOF
}

sub parse_version_name {
    my ($name) = @_;
    $name =~ /^([0-9]{4})([0-9]{2})([0-9]{2})-([0-9]{2})([0-9]{2})$/ or return undef;
    my ($y, $m, $d, $h, $min) = ($1, $2, $3, $4, $5);
    my $time = eval { timelocal(0, $min, $h, $d, $m - 1, $y - 1900) };
    return $time;
}

sub get_android_code {
    my ($t) = @_;
    return $ANCHOR_EPOCH_SECS + floor(($t - $ANCHOR_EPOCH_SECS) / $SECS_PER_INCREMENT);
}

sub get_android_name {
    my ($t) = @_;
    return strftime("%Y%m%d-%H%M", localtime($t));
}

sub name_to_msix {
    my ($name) = @_;
    $name =~ /^([0-9]{4})([0-9]{2})([0-9]{2})-([0-9]{4})$/ or return "ERROR";
    my ($y, $m, $d, $hm) = ($1, $2, $3, $4);

    my @parts = ($y, "${m}${d}", $hm, "0");

    # Strip leading zeros (MS Store requirement)
    @parts = map { s/^0+([1-9])/$1/r } @parts;
    @parts = map { s/^0+$/0/r } @parts;

    return join(".", @parts);
}

# --- EXECUTION ---

# 0. Set default to --all if no action/report flags are provided.
# Providing ONLY --time or --versionname also counts as wanting a default report.
my @action_keys = grep { $_ !~ /^(time|versionname|name)$/ } keys %opts;
if (!@action_keys) {
    $opts{all} = 1;
}

# 1. Determine time context (TRUE RAW TIME)
my $input_time = $opts{time} // time();

# 2. Derive the Minute-Aligned Baseline (:00 seconds)
# Preference: --versionname > --chk-versionname > --time/now
my $target_name  = $opts{'versionname'} // $opts{'chk-versionname'} // get_android_name($input_time);
my $aligned_time = parse_version_name($target_name);

# Multi-platform reports
if ($opts{android}) {
    print "Android versionCode: " . get_android_code($aligned_time) . "\n";
    print "Android versionName: " . $target_name . "\n";
}

if ($opts{windows}) {
    print "Windows MSIX Version: " . name_to_msix($target_name) . "\n";
}

if ($opts{all}) {
    printf("%-20s : %s\n", "Unix Timestamp (now)", $input_time);
    printf("%-20s : %s\n", "App versionName", $target_name);
    printf("%-20s : %s\n", "Android versionCode", get_android_code($aligned_time));
    printf("%-20s : %s\n", "MSIX Version", name_to_msix($target_name));
}

# Single string getters (always aligned)
if ($opts{'get-android-versioncode'}) { print get_android_code($aligned_time) . "\n"; }
if ($opts{'get-versionname'})         { print $target_name . "\n"; }
if ($opts{'get-msix-version'})        { print name_to_msix($target_name) . "\n"; }

# --- VALIDATION LOGIC ---

if (defined $opts{'chk-versionname'}) {
    if (!defined $opts{'chk-android-versioncode'} && !defined $opts{'chk-msix-version'}) {
        print "ERROR: --chk-versionname provided, but nothing to compare against.\n";
        print "       Please provide --chk-android-versioncode and/or --chk-msix-version.\n";
        exit 1;
    }

    my $start_time = parse_version_name($opts{'chk-versionname'});
    if (!defined $start_time) {
        print "ERROR: Invalid VersionName format ($opts{'chk-versionname'}). Expected YYYYMMDD-HHMM.\n";
        exit 1;
    }

    my $fail = 0;

    # Validate Code if provided
    if (defined $opts{'chk-android-versioncode'}) {
        my $expected_code = get_android_code($start_time);
        if ($opts{'chk-android-versioncode'} == $expected_code) {
            print "[ PASS ] Android versionCode ($opts{'chk-android-versioncode'}) matches Name ($opts{'chk-versionname'}) precisely.\n";
        } else {
            print "[ FAIL ] Android versionCode ($opts{'chk-android-versioncode'}) mismatch.\n";
            print "         Expected: $expected_code\n";
            $fail = 1;
        }
    }

    # Validate MSIX if provided
    if (defined $opts{'chk-msix-version'}) {
        my $expected_msix = name_to_msix($opts{'chk-versionname'});
        if ($opts{'chk-msix-version'} eq $expected_msix) {
            print "[ PASS ] MSIX Version ($opts{'chk-msix-version'}) matches Name mapping.\n";
        } else {
            print "[ FAIL ] MSIX Version ($opts{'chk-msix-version'}) does not match Name mapping.\n";
            print "         Expected: $expected_msix\n";
            $fail = 1;
        }
    }

    exit $fail;
}

