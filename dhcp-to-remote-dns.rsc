#!rsc by RouterOS
# =========================================
# RouterOS script: dhcp-to-remote-dns
# This script integrates with Bind (Technitium) DNS Server to add, update, or remove A records
# 
# provides: lease-script, order=30
# requires RouterOS, version=7.15
# 
# License: GPL-3.0
# Copyright (c) 2025 Dima V. Demianenko <dima.v.demianenko@gmail.com>
# =========================================
#              Script Logic
# =========================================
:local ExitOK false;
:onerror Err {
  :global GlobalConfigReady; :global GlobalFunctionsReady;
  :retry { :if ($GlobalConfigReady != true || $GlobalFunctionsReady != true) \
  do={ :error ("Global config and/or functions not ready."); }; } delay=500ms max=50;
  :local ScriptName [ :jobname ];
  :global Domain;
  :global Identity;
  :global LeaseBound;
  :global CleanName
  :global EitherOr
  :global LogPrint;
  :global LogPrintOnce;
  :global ParseKeyValueStore;  
  :global ScriptLock;

  :if ([ $ScriptLock $ScriptName 10 ] = false) do={
    :set ExitOK true;
    :error false;
  }

  # =========================================
  #              Configuration 
  # =========================================
  :local remoteDnsIP "INSERT_REMOTE_DNS_IP_HERE"
  :local tsigKeyName "INSERT_TSIG_KEY_NAME_HERE"
  :local tsigKeyValue "INSERT_TSIG_KEY_VALUE_HERE"
  :local defaultTTL "300"
  # =========================================

  :foreach Lease in=[ /ip/dhcp-server/lease/find where status=bound ] do={
    :local LeaseVal;
    :do {
    :set LeaseVal [ /ip/dhcp-server/lease/get $Lease ];
    :if ([ :len [ /ip/dhcp-server/lease/find where active-mac-address=($LeaseVal->"active-mac-address") status=bound ] ] > 1) do={
      $LogPrintOnce info $ScriptName ("Multiple bound leases found for mac-address " . ($LeaseVal->"active-mac-address") . "!");
      }
    } on-error={
      $LogPrint error $ScriptName ("A lease just vanished, ignoring.");
    }
    :if ([ :len ($LeaseVal->"active-address") ] > 0) do={
      :local LeaseActIP ($LeaseVal->"active-address");
      :local MacDash [ $CleanName ($LeaseVal->"active-mac-address") ];
      :local HostName [ $CleanName [ $EitherOr ([ $ParseKeyValueStore ($LeaseVal->"comment") ]->"hostname") ($LeaseVal->"host-name") ] ];
      :local Network [ /ip/dhcp-server/network/find where ($LeaseVal->"active-address") in address ];
      :local NetworkVal;
      :if ([ :len $Network ] > 0) do={
        :set NetworkVal [ /ip/dhcp-server/network/get ($Network->0) ];
      }
      :local NetworkInfo [ $ParseKeyValueStore ($NetworkVal->"comment") ];
      :local NetDomain ([ $IfThenElse ([ :len ($NetworkInfo->"name-extra") ] > 0) ($NetworkInfo->"name-extra" . ".") ] . \
        [ $EitherOr [ $EitherOr ($NetworkInfo->"domain") ($NetworkVal->"domain") ] $Domain ]);
      # :local FullA ($MacDash . "." . $NetDomain);
      :local FullCN ($HostName . "." . $NetDomain);
      $LogPrint debug $ScriptName ("Adding/Updating A record: $FullCN -> $LeaseActIP");
      :if ([:typeof $LeaseBound] = "nil") do={
        $LogPrint info $ScriptName ("LeaseBound not provided for $HostName. Skipping.");
      :quit
      } else {
        :do {
          :local operationTTL $defaultTTL
          :local logAction "Adding/Updating"
          :if ($LeaseBound = 0) do={
          :set operationTTL "0"
          :set logAction "Removing"
          }
          /tool dns-update dns-server=$remoteDnsIP zone=$NetDomain name=$HostName address=$LeaseActIP ttl=$operationTTL key-name=$tsigKeyName key=$tsigKeyValue
          $LogPrint info $ScriptName ("$logAction A record: $FullCN -> $LeaseActIP");
        } on-error={
          $LogPrint error $ScriptName ("Can't $logAction A record for $FullCN: $error")
        }
      }
    } else={
      $LogPrint debug $ScriptName ("No address available... Ignoring.");
    }
  }
} do={
:global ExitError; $ExitError $ExitOK [ :jobname ] $Err;
}
