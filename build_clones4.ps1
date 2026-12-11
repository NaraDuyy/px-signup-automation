function New-Hex([int]$n) { -join ((48..57) + (97..102) | Get-Random -Count $n | ForEach-Object { [char]$_ }) }
function New-Dig([int]$n) { -join ((48..57) | Get-Random -Count $n | ForEach-Object { [char]$_ }) }
function Log($m) { Add-Content 'C:\px-signup\build4.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$base = 'C:\LDPlayer\LDPlayer9\vms'
$cfgTpl = Get-Content "$base\config\leidian2.config" -Raw
$n2 = 2
foreach ($n in 4..10) {
    $dir = "$base\leidian$n"
    $cfgPath = "$base\config\leidian$n.config"
    $disk = "$dir\data.vmdk"
    if (-not (Test-Path $disk)) { Log "rb$n NO_DISK skip"; continue }
    $mac = '00DB' + (New-Hex 8).ToUpper()
    $imei = '86' + (New-Dig 13)
    $imsi = '46000' + (New-Dig 10)
    $sim = '898600' + (New-Dig 14)
    $aid = New-Hex 16
    $u = '{0:d2}' -f $n
    $vbox = @"
<?xml version="1.0" encoding="utf-8"?>
<VirtualBox xmlns="http://www.virtualbox.org/" version="1.18-windows">
  <Machine uuid="{20160302-aaaa-aaaa-0eee-0000000000$u}" name="leidian$n" OSType="Linux26_64">
    <MediaRegistry>
      <HardDisks>
        <HardDisk uuid="{20160302-bbbb-bbbb-0eee-000000000000}" location="C:\LDPlayer\LDPlayer9\system.vmdk" format="VMDK" type="Readonly"/>
        <HardDisk uuid="{20160302-cccc-cccc-0eee-0000000000$u}" location="data.vmdk" format="VMDK" type="Normal"/>
      </HardDisks>
    </MediaRegistry>
    <ExtraData>
      <ExtraDataItem name="VBoxInternal/Devices/fastpipe/0/PCIBusNo" value="0"/>
      <ExtraDataItem name="VBoxInternal/Devices/fastpipe/0/PCIDeviceNo" value="18"/>
      <ExtraDataItem name="VBoxInternal/Devices/fastpipe/0/PCIFunctionNo" value="0"/>
      <ExtraDataItem name="VBoxInternal/Devices/fastpipe/0/Trusted" value="1"/>
      <ExtraDataItem name="VBoxInternal/PDM/Devices/fastpipe/Path" value="fastpipe.dll"/>
    </ExtraData>
    <Hardware>
      <CPU count="1"><LongMode enabled="true"/></CPU>
      <Memory RAMSize="1536"/>
      <Paravirt provider="Default"/>
      <Boot>
        <Order position="1" device="HardDisk"/>
        <Order position="2" device="None"/>
        <Order position="3" device="None"/>
        <Order position="4" device="None"/>
      </Boot>
      <Display controller="None" VRAMSize="9"/>
      <RemoteDisplay enabled="false"></RemoteDisplay>
      <BIOS>
        <IOAPIC enabled="true"/>
        <Logo fadeIn="false" fadeOut="false" displayTime="0"/>
        <BootMenu mode="Disabled"/>
      </BIOS>
      <Network>
        <Adapter slot="0" enabled="true" MACAddress="$mac" cable="true" type="virtio">
          <DisabledModes>
            <InternalNetwork name="intnet"/>
            <NATNetwork name="NatNetwork"/>
          </DisabledModes>
          <NAT></NAT>
        </Adapter>
      </Network>
      <UART><Port slot="0" enabled="false" IOBase="0x3f8" IRQ="4" path="C:\Users\Administrator\AppData\Roaming\ChangZhi2\kernel.log" hostMode="RawFile"/></UART>
      <LPT><Port slot="1" enabled="false" IOBase="0x378" IRQ="7"/></LPT>
      <AudioAdapter driver="Null" enabled="false"/>
      <RTC localOrUTC="UTC"/>
      <SharedFolders></SharedFolders>
      <GuestProperties></GuestProperties>
    </Hardware>
    <StorageControllers>
      <StorageController name="VirtIO" type="VirtioSCSI" PortCount="3" useHostIOCache="true" Bootable="true">
        <AttachedDevice type="HardDisk" hotpluggable="false" port="1" device="0">
          <Image uuid="{20160302-cccc-cccc-0eee-0000000000$u}"/>
        </AttachedDevice>
      </StorageController>
    </StorageControllers>
  </Machine>
</VirtualBox>
"@
    Set-Content -Path "$dir\leidian.vbox" -Value $vbox -Encoding UTF8
    $c = $cfgTpl
    $c = $c -replace '"propertySettings.phoneIMEI": "[^"]*"', ('"propertySettings.phoneIMEI": "' + $imei + '"')
    $c = $c -replace '"propertySettings.phoneIMSI": "[^"]*"', ('"propertySettings.phoneIMSI": "' + $imsi + '"')
    $c = $c -replace '"propertySettings.phoneSimSerial": "[^"]*"', ('"propertySettings.phoneSimSerial": "' + $sim + '"')
    $c = $c -replace '"propertySettings.phoneAndroidId": "[^"]*"', ('"propertySettings.phoneAndroidId": "' + $aid + '"')
    $c = $c -replace '"propertySettings.macAddress": "[^"]*"', ('"propertySettings.macAddress": "' + $mac + '"')
    $c = $c -replace '"statusSettings.playerName": "[^"]*"', ('"statusSettings.playerName": "rb' + $n + '"')
    Set-Content -Path $cfgPath -Value $c -Encoding UTF8
    Start-Sleep -Milliseconds 400
    & $ld modify --index $n --cpu 2 --memory 2048 --resolution 720,1280,320 | Out-Null
    Log "rb$n vbox=$(Test-Path "$dir\leidian.vbox") cfg=$(Test-Path $cfgPath) mod_rc=$LASTEXITCODE"
}
Log 'BUILD4_DONE'
