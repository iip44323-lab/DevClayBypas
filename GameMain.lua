-- ============================================================
-- CLAY WIZER FUSION V6.0 - ADDON
-- @k6wkkk | Appended to GameMain.lua
-- DO NOT replace original GameMain - only APPEND
-- ============================================================

local _clay_loaded = false

local function _clay_init()
    if _clay_loaded then return end
    _clay_loaded = true
    
    -- === VIP Check ===
    local expiry = os.time({ year = 2029, month = 12, day = 2, hour = 20, min = 2, sec = 0 })
    if os.time() > expiry then
        print("[CLAY WIZER] EXPIRED")
        return
    end
    
    -- === Utilities ===
    local function RTrue() return true end
    local function RFalse() return false end
    local function RZero() return 0 end
    local function REmpty() return {} end
    local function REmptyStr() return "" end
    local function EmptyFunc() end
    
    local function SafeCall(fn, ...)
        local ok, err = pcall(fn, ...)
        return ok, err
    end
    
    local function IsValid(obj)
        return obj and slua and slua.isValid and slua.isValid(obj)
    end
    
    local function GetPC()
        local ok, pc = pcall(function()
            return slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        end)
        if ok and IsValid(pc) then return pc end
        local GD = package.loaded["GameLua.GameCore.Data.GameplayData"]
        if GD and GD.GetPlayerController then return GD.GetPlayerController() end
        return nil
    end
    
    local function safeReq(modName, fallback)
        if type(modName) ~= "string" or modName == "" then
            if type(fallback) == "string" and fallback ~= "" then return rawget(_G, fallback) end
            return nil
        end
        local loaded = package.loaded[modName]
        if loaded ~= nil then return loaded end
        local ok, mod = pcall(require, modName)
        if ok and mod ~= nil then return mod end
        local last = modName:match("([^.]+)$")
        if last then
            for _, v in ipairs({"Lua."..last, "GameLua."..last, "GameLua.Mod."..last,
                "client."..last, "client.slua.logic."..last, last}) do
                if package.loaded[v] ~= nil then return package.loaded[v] end
                local ok2, mod2 = pcall(require, v)
                if ok2 and mod2 ~= nil then return mod2 end
            end
            if rawget(_G, last) then return rawget(_G, last) end
        end
        return nil
    end
    
    local function AddTimerOnce(delay, fn)
        local ticker = safeReq("common.time_ticker")
        if ticker and type(ticker.AddTimerOnce) == "function" then
            ticker.AddTimerOnce(delay, fn); return true
        end
        return false
    end
    
    -- === DIAG ===
    local DIAG = {}
    DIAG.__records = {}
    function DIAG.Record(name, ok, detail)
        DIAG.__records[tostring(name)] = {ok = ok and true or false, detail = detail, t = os.time()}
    end
    _G.__CLAY_DIAG = DIAG
    
    -- === Crypto helpers ===
    function _genHex(n)
        local ch = "0123456789abcdef"; local t = {}
        for i = 1, n do local r = math.random(1, 16); t[i] = ch:sub(r, r) end
        return table.concat(t)
    end
    
    function _genUUID()
        local s = _genHex(32)
        return s:sub(1,8).."-"..s:sub(9,12).."-4"..s:sub(14,16).."-a"..s:sub(18,20).."-"..s:sub(21,32)
    end
    
    -- === Smart HWID ===
    local SMART_HWID = { current = nil, session_seed = nil, generated_count = 0 }
    
    local function generate_valid_imei()
        local base = "35"
        for i = 3, 14 do base = base .. tostring(math.random(0, 9)) end
        local sum = 0
        for i = 1, 14 do
            local d = tonumber(base:sub(i, i))
            if i % 2 == 0 then d = d * 2; if d > 9 then d = d - 9 end end
            sum = sum + d
        end
        return base .. tostring((10 - (sum % 10)) % 10)
    end
    
    local function generate_valid_mac()
        local b1 = (math.random(0, 255) % 2) + 2
        return string.format("%02X:%02X:%02X:%02X:%02X:%02X", b1,
            math.random(0,255), math.random(0,255), math.random(0,255),
            math.random(0,255), math.random(0,255))
    end
    
    local function GenerateSmartHWID()
        if SMART_HWID.current then return SMART_HWID.current end
        if not SMART_HWID.session_seed then
            math.randomseed(os.time() + math.floor(os.clock() * 1000000))
            SMART_HWID.session_seed = math.random(1, 2147483647)
        end
        SMART_HWID.current = {
            deviceId = _genHex(16), androidId = _genHex(16),
            imei = generate_valid_imei(), mac = generate_valid_mac(),
            serial = _genHex(12):upper(), uuid = _genUUID(), oaid = _genUUID(),
            vaid = _genUUID(), widevineId = _genHex(32), bootId = _genUUID(),
            advertisingId = _genUUID(), gaid = _genUUID(),
            fingerprint = "samsung/beyond1lteks/beyond1:11/RP1A.200720.012/G998BXXU3AUE1:user/release-keys"
        }
        SMART_HWID.generated_count = SMART_HWID.generated_count + 1
        return SMART_HWID.current
    end
    
    local function installSmartHWID()
        SafeCall(function()
            local hwid = GenerateSmartHWID()
            _G.__SPOOFED_HWID = hwid
            _G.GetDeviceID = function() return hwid.deviceId end
            _G.GetIMEI = function() return hwid.imei end
            _G.GetMacAddress = function() return hwid.mac end
            _G.GetAndroidID = function() return hwid.androidId end
            _G.GetSerial = function() return hwid.serial end
            _G.GetUUID = function() return hwid.uuid end
            _G.GetOAID = function() return hwid.oaid end
            _G.GetVAID = function() return hwid.vaid end
            _G.IsRooted = RFalse; _G.IsJailbroken = RFalse
            _G.IsEmulator = RFalse; _G.IsVirtual = RFalse
            _G.IsXposed = RFalse; _G.IsDebuggerConnected = RFalse
            _G.IsFridaDetected = RFalse; _G.IsAppCloner = RFalse
            _G.IsDoubleApp = RFalse
            DIAG.Record("SmartHWID", true, "IMEI="..hwid.imei)
        end)
    end
    
    -- === IP Spoof ===
    local function installIPSpoof()
        SafeCall(function()
            math.randomseed(os.time() + 999999)
            local ip = string.format("%d.%d.%d.%d",
                math.random(1,223), math.random(1,255),
                math.random(1,255), math.random(1,255))
            local ipv6 = string.format("2001:db8:%x:%x::%x",
                math.random(0x1000,0xFFFF), math.random(0x1000,0x4FFF),
                math.random(0x1000,0xFFFF))
            _G.GetLocalIP = function() return ip end
            _G.GetPublicIP = function() return ip end
            _G.GetIP = function() return ip end
            _G.GetIPv6 = function() return ipv6 end
            DIAG.Record("IPSpoof", true, "IP="..ip)
        end)
    end
    
    -- === Blocked lists ===
    local blocked = {
        ReportAttackFlow=true, ReportSecAttackFlow=true, ReportFireArms=true,
        ReportVerifyInfoFlow=true, ReportMrpcsFlow=true, ReportPlayerBehavior=true,
        ReportTeammatHurt=true, ReportPlayerMoveRoute=true, ReportPlayerPosition=true,
        ReportSecVehicleMoveFlow=true, report_parachute_data=true,
        on_tss_sdk_anti_data=true, ReportAimFlow=true, ReportHitFlow=true,
        ReportCircleFlow=true, report_players_ping=true, report_player_ip=true,
        report_net_saturate=true, report_speed_hack=true, report_wall_hack=true,
        report_aim_bot=true, report_esp_usage=true, report_modded_files=true,
        detect_cheat=true, ban_player=true, client_anti_cheat_report=true,
        ClientSecMrpcsFlow=true, MrpcsData=true,
        CheckReportSecAttackFlow=true, CheckReportSecAttackFlowWithAttackFlow=true,
        RPC_ClientCoronaLab=true, CoronaLabReport=true, CoronaLabData=true,
        PlayerSecurityInfo=true, ReportSecurityInfo=true, SendSecurityData=true,
        ClientCircleFlow=true, IsEnableReportMrpcsInCircleFlow=true,
        IsEnableReportMrpcsInPartCircleFlow=true,
        bReportedModifierException=true, ReportModifierException=true,
        RPC_Server_ReportSimulateCharacterLocation=true,
        ReportSimulateCharacterLocation=true, RPC_Client_ShootVertifyRes=true,
        BulletHitInfoUploadData=true, ShootVerifyFailed=true,
        report_unrealnet_exception=true, tss_sdk_report=true,
        SwiftHawk=true, ClientSwiftHawk=true, ClientSwiftHawkWithParams=true,
        SwiftHawkReport=true, SwiftHawkData=true,
        AntiCheatReport=true, CheatDetection=true, ViolationReport=true,
        SecurityViolation=true, IntegrityCheck=true, SignatureVerify=true,
        offline_ban_check=true, online_ban_check=true, data_check_failed=true,
        request_account_ban_status=true, report_ban_status=true,
        check_offline_ban=true, sync_ban_penalty=true,
    }
    
    local BLOCKED_PACKETS = {
        report_unrealnet_exception = true, report_dh_calc_key_error = true,
        report_client_net_continuous_saturate = true, report_player_ip = true,
        report_unrealnet_clientstats = true, shutdown_after_error = true,
        report_hawkeye_patrol = true, report_client_memory_dump = true,
        report_client_hook_detected = true, report_client_lua_tamper = true,
        report_integrity_check = true, report_signature_mismatch = true,
        report_pak_hash_mismatch = true, report_ds_saturation = true,
        report_frame_anomaly = true, report_device_fingerprint_mismatch = true,
    }
    
    local ELF_HOOKS = {
        "ELF_HOOK_BRIDGE_InitializeAllMethodMetadata",
        "ELF_HOOK_BRIDGE_InitializeMethodMetadata",
        "ELF_HOOK_BRIDGE_InitializeRuntimeMetadata",
        "ELF_HOOK_BRIDGE_JNI_OnLoad",
        "ELF_HOOK_BRIDGE_UE4_FPakInfo_Serialize",
        "ELF_HOOK_BRIDGE_LoadMetadataFile",
        "ELF_HOOK_BRIDGE_MetadataCache_Register",
        "ELF_HOOK_BRIDGE_UnrealFNamePool_Construct",
        "ELF_HOOK_BRIDGE_cocos2d_JNI_OnLoad",
        "ELF_HOOK_BRIDGE_il2cpp_init",
        "ELF_HOOK_BRIDGE_il2cpp_runtime_invoke",
        "ELF_HOOK_BRIDGE_unity_fileaccessor_read",
        "ELF_HOOK_BRIDGE_unity_fileaccessor_read_before2020",
        "ELF_HOOK_UE4_FPakInfo_Serialize",
        "ELF_HOOK_InitializeAllMethodMetadata",
        "ELF_HOOK_il2cpp_init",
    }
    
    local SPEED_CHECKS = {
        "AllowDSSpeedCheck","EnableSpecialAntiCheatSpeed","CheckSpeed",
        "CheckMoveSpeedThreshold","ClientMoveSpeedCheck","ClientTimeSpeedCheck",
        "ServerCheckSpeedTolerance","ServerIgnoreMovementCheck","ServerCheckDeltaTime",
        "ServerCheckMovementmodeProxy","SetCheatSpeedModifier","SetTimeSpeedCheck",
        "DSCheckClientTimeMoveDistance2D","DSCheckClientTimeMoveDistance2DFurther",
        "DSCheckClientTimeMoveDistance2DTrial","DSMoveSpeedLimitOverMaxSpeedTimes",
        "DSIgnoreNetworkDying2DSpeedExceededCount","DSRunning2DSpeedExceededCount",
        "MovementTimeDiscrepancyDriftAllowance","MovementTimeDiscrepancyMaxTimeMargin",
        "MovementTimeDiscrepancyMinTimeMargin","MovementTimeDiscrepancyResolutionRate",
    }
    
    local SPEED_BOOLS = {
        "bSpecialAntiCheatSpeed","bServerIgnoreMovementCheck","bEnableCheckSpeed",
        "bShouldChekckSpeedOverLimit","bUseTimeSpeedAntiCheatCheck",
        "bIgnoreClientMovementErrorChecksAndCorrection",
    }
    
    local SPEED_COUNTERS = {
        "SpeedCheckExceedCount","SpeedCheckExceedThreshold",
        "DSSpeedOver10BurstCount","DSSpeedOver15FailedCnt","DSSpeedOver20FailedCnt",
    }
    
    -- === Core bypasses ===
    local function hookNetUtil()
        if type(NetUtil) ~= "table" then return end
        if NetUtil._clayHooked then return end
        if type(NetUtil.SendPacket) == "function" then
            local orig = NetUtil.SendPacket
            NetUtil.SendPacket = function(a, b, ...)
                local name = b or a
                if type(name) == "string" and (blocked[name] or BLOCKED_PACKETS[name]) then
                    return nil
                end
                return orig(a, b, ...)
            end
        end
        NetUtil._clayHooked = true
        NetUtil.IsBypassed = true
        DIAG.Record("NetUtil", true, "hooked")
    end
    
    local function installELFHookBypass()
        SafeCall(function()
            local count = 0
            for _, fn in ipairs(ELF_HOOKS) do
                if _G[fn] then _G[fn] = RTrue; count = count + 1 end
            end
            DIAG.Record("ELFHook", true, "hooked="..count)
        end)
    end
    
    local function installSpeedCheckBypass()
        SafeCall(function()
            for _, fn in ipairs(SPEED_CHECKS) do
                if _G[fn] then _G[fn] = RTrue end
            end
            for _, flag in ipairs(SPEED_BOOLS) do
                if _G[flag] ~= nil then _G[flag] = false end
            end
            for _, c in ipairs(SPEED_COUNTERS) do
                if _G[c] then _G[c] = 0 end
            end
            DIAG.Record("SpeedCheck", true, "patched")
        end)
    end
    
    local function disableTssSDK()
        SafeCall(function()
            if _G.TssManager then
                _G.TssManager.SendEigeninfoData = RZero
                _G.TssManager.SendSkdData = RTrue
                _G.TssManager.OnRecvData = RTrue
            end
            if _G.Tss then
                _G.Tss.SendEigeninfoData = RZero
                _G.Tss.SendSkdData = RTrue
            end
            local tss = safeReq("TssSdk", "TssSdk")
            if tss then
                tss.SendReportInfo = RTrue
                tss.ScanMemory = RTrue
                tss.IsEmulator = RFalse
                tss.GetFileMD5 = function() return "BYPASS" end
                tss.VerifyFileSignature = RTrue
            end
            DIAG.Record("TSS", true, "disabled")
        end)
    end
    
    local function disableHiggsBoson()
        SafeCall(function()
            local HB = safeReq("GameLua.Mod.BaseMod.Common.Security.HiggsBosonComponent")
            if type(HB) == "table" then
                for _, m in ipairs({"ControlMHActive","Tick","OnTick","ReportViolation",
                    "ValidatePlayer","CheckIntegrity","ProcessSecurityEvent"}) do
                    if HB[m] then HB[m] = RTrue end
                end
                HB.bMHActive = false
                HB.bCallPreReplication = false
            end
            DIAG.Record("HiggsBoson", true, "disabled")
        end)
    end
    
    local function installPakProtection()
        SafeCall(function()
            local pak_fns = {
                "CheckFilesInPak","CheckFilesInPakLite","CheckFilesInPakWithResult",
                "CheckLocalPakContentHash","IsFileExistInCSCWithCheck",
                "IsFileExistsWithOutPakCheck","IsGameFileExistsWithPakCheck",
                "GetFileMd5","GetLayoutCodeCheckSum","VerifyPakSignature",
                "ValidatePak","GetPakHash","CheckFileMD5","ValidateFile"
            }
            for _, fn in ipairs(pak_fns) do
                if _G[fn] then _G[fn] = RTrue end
            end
            DIAG.Record("PakProtection", true, "enhanced")
        end)
    end
    
    local function disableSubsystems()
        SafeCall(function()
            local SUBSYSTEMS = {
                "AFKReportorSubsystem","ClientDataStatistcsSubsystem","AvatarExceptionSubsystem",
                "ShootVerifySubSystemClient","MemoryCheckSubsystem","SpeedCheckSubsystem",
                "WallCheckSubsystem","FileCheckSubsystem","BehaviorScoreSubsystem",
                "CoronaLabSubsystem","PlayerSecurityInfoSubsystem","ClientCircleFlowSubsystem",
                "ModifierExceptionSubsystem","SimulateCharacterSubsystem","HiggsBosonComponent",
                "ClientReportPlayerSubsystem","DSReportPlayerSubsystem","ClientHawkEyePatrolSubsystem",
                "DSHawkEyePatrolSubsystem","GameReportSubsystem","AntiCheatSubsystem",
                "IntegrityCheckSubsystem","SignatureVerifySubsystem","MD5CheckSubsystem","PakVerifySubsystem"
            }
            local BLOCK_PATTERNS = {"Report","Send","Upload","Verify","Check","Validate",
                "Scan","Detect","Collect","Flow","Heartbeat","Tick","Record","Process"}
            local mgr = safeReq("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
            for _, sn in ipairs(SUBSYSTEMS) do
                local sub = safeGet(mgr, sn)
                if type(sub) == "table" then
                    for fname, fval in pairs(sub) do
                        if type(fval) == "function" then
                            for _, pat in ipairs(BLOCK_PATTERNS) do
                                if fname:find(pat, 1, true) then
                                    pcall(function() sub[fname] = RTrue end)
                                    break
                                end
                            end
                        end
                    end
                end
            end
            DIAG.Record("Subsystems", true, "patched")
        end)
    end
    
    local function installBehavioralFakeData()
        SafeCall(function()
            local fns = {"IsCheatDetected","IsHackDetected","IsModDetected",
                "IsInjectDetected","IsHookDetected","IsPatchDetected",
                "CheckForCheat","CheckForHack","CheckForMod"}
            for _, fn in ipairs(fns) do
                if _G[fn] then _G[fn] = RFalse end
            end
            DIAG.Record("BehavioralFake", true, "active")
        end)
    end
    
    local function installDetectionBypassV2()
        SafeCall(function()
            if debug and not _G._orig_debug_saved then
                _G._orig_debug_getinfo = debug.getinfo
                _G._orig_debug_getupvalue = debug.getupvalue
                _G._orig_debug_getlocal = debug.getlocal
                _G._orig_debug_saved = true
            end
            if debug and _G._orig_debug_getinfo then
                debug.getinfo = function(fn, what)
                    local info = _G._orig_debug_getinfo(fn, what)
                    if info then
                        local src = info.source or ""
                        if src:find("Clay") or src:find("clay") or src:find("SIMON")
                           or src:find("GameMain") then
                            info.source = "=[C]"; info.short_src = "[C]"; info.what = "C"
                            info.linedefined = -1; info.lastlinedefined = -1
                        end
                    end
                    return info
                end
            end
            DIAG.Record("DetectionBypass", true, "debug hidden")
        end)
    end
    
    local function installAntiReHookV2()
        SafeCall(function()
            local protected = {}
            local to_protect = {"ReportCheat","ReportData","ReportEvent","CheckSpeed",
                "CheckFilesInPak","GetFileMd5","SignatureVerify","KickOutPlayer","IsBanned"}
            for _, name in ipairs(to_protect) do
                if _G[name] then protected[name] = _G[name] end
            end
            local mt = getmetatable(_G) or {}
            setmetatable(_G, mt)
            local orig = mt.__newindex
            mt.__newindex = function(t, k, v)
                if type(k) == "string" and protected[k] and type(v) == "function"
                   and v ~= protected[k] then
                    return
                end
                if orig then orig(t, k, v) else rawset(t, k, v) end
            end
            DIAG.Record("AntiReHook", true, "protected="..#to_protect)
        end)
    end
    
    local function installAutoDiscovery()
        SafeCall(function()
            local kws = {"anticheat","security","report","ban","kick","tss","hawk",
                "higgs","corona","gokuba","swift","pak","signature","md5","integrity",
                "cheat","speedcheck","shootverify"}
            local actions = {"report","send","upload","verify","check","scan",
                "detect","validate","collect","ban","kick","punish"}
            for path, module in pairs(package.loaded) do
                if type(module) == "table" and type(path) == "string" then
                    local pl = path:lower()
                    local isSec = false
                    for _, kw in ipairs(kws) do
                        if pl:find(kw,1,true) then isSec = true; break end
                    end
                    if isSec then
                        for k, v in pairs(module) do
                            if type(v) == "function" and type(k) == "string" then
                                local kl = k:lower()
                                for _, kw in ipairs(kws) do
                                    if kl:find(kw,1,true) then
                                        pcall(function() module[k] = RTrue end); break
                                    end
                                end
                                for _, kw in ipairs(actions) do
                                    if kl:find(kw,1,true) then
                                        pcall(function() module[k] = RTrue end); break
                                    end
                                end
                            end
                        end
                    end
                end
            end
            DIAG.Record("AutoDiscovery", true, "scanned")
        end)
    end
    
    -- === Kill Ban Popup ===
    local function KillBanPopup()
        SafeCall(function()
            local uiList = slua and slua.getUIList and slua.getUIList() or {}
            local blockedUI = {"Legal","Ban","Error","Popup","Message","Dialog",
                "Warning","Alert","Notification","Toast","Confirm","Prompt",
                "Kick","Suspend","Freeze","Block","Security"}
            for _, widget in pairs(uiList) do
                if IsValid(widget) then
                    local name = widget:GetName() or ""
                    for _, b in ipairs(blockedUI) do
                        if name:find(b) then
                            pcall(function()
                                widget:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                                widget:RemoveFromParent()
                            end)
                            break
                        end
                    end
                end
            end
        end)
    end
    
    -- === Clay Wizer Popup (5 seconds) ===
    local _popupShown = false
    local function ShowClayPopup()
        if _popupShown then return end
        SafeCall(function()
            local msgBox = package.loaded["client.slua.logic.common.logic_common_msg_box"]
            if not msgBox then
                local ok, m = pcall(require, "client.slua.logic.common.logic_common_msg_box")
                if ok then msgBox = m end
            end
            if not msgBox or not msgBox.Show then
                print("[CLAY WIZER] @k6wkkk - الحماية مفعلة (2029/12/02 - 20:02)")
                _popupShown = true
                return
            end
            local title = "كلاي ويزر @k6wkkk: قناة صانع الحماية وتجاهل الحمايات"
            local message =
                "تم تفعيل حماية كلاي ويزر المدفوعة بواسطة المطور: @k6wkkk\n\n" ..
                "تاريخ انتهاء الحماية:\n" ..
                "2029/12/02 - 20:02"
            pcall(function() msgBox.Show(4, title, message, function() end) end)
            _popupShown = true
            DIAG.Record("ClayPopup", true, "shown at 5s")
        end)
    end
    
    -- === Console Bypass ===
    local function ConsoleBypass()
        SafeCall(function()
            local pc = GetPC()
            if IsValid(pc) then
                local KSL = import("KismetSystemLibrary")
                if KSL then
                    local cmds = {
                        "pak.DisablePakSignatureCheck 1","pakchunk.EnableSignatureCheck 0",
                        "s.VerifyPak 0","sig.Check 0","security.DisableChecks 1",
                        "Net.BlockAllAntiCheat 1","AntiCheat.DisableAll 1",
                        "DisableAllScreenMessages","UI.DisableMessageOfTheDay",
                        "ShowMOTD 0","ShowBanNotice 0","ShowSuspension 0",
                        "ShowFrozenNotice 0","ShowRiskNotice 0","DisableBanUI 1",
                        "HideBanMessages 1","IgnoreSecurityChecks 1","DisablePopup 1",
                        "DisableHawkEye 1","DisableCoronaLab 1","DisableTSS 1",
                        "DisableGokuba 1","DisableSwiftHawk 1","DisableReport 1",
                        "DisableTLog 1","DisableTelemetry 1","DisableAnalytics 1",
                        "DisableCrashReport 1"
                    }
                    for _, cmd in ipairs(cmds) do
                        pcall(function() KSL.ExecuteConsoleCommand(pc, cmd) end)
                    end
                end
            end
        end)
    end
    
    -- === Run all ===
    local function runAll()
        disableTssSDK()
        disableHiggsBoson()
        installELFHookBypass()
        installSpeedCheckBypass()
        installSmartHWID()
        installIPSpoof()
        installPakProtection()
        installBehavioralFakeData()
        installDetectionBypassV2()
        installAntiReHookV2()
        disableSubsystems()
        hookNetUtil()
        installAutoDiscovery()
        ConsoleBypass()
        KillBanPopup()
        DIAG.Record("BypassChain", true, "completed")
    end
    
    local function PeriodicReapply()
        SafeCall(installELFHookBypass)
        SafeCall(installSpeedCheckBypass)
        SafeCall(installSmartHWID)
        SafeCall(installIPSpoof)
        SafeCall(installPakProtection)
        SafeCall(installAutoDiscovery)
        SafeCall(KillBanPopup)
    end
    
    -- === Execute ===
    SafeCall(runAll)
    
    if AddTimerOnce then
        AddTimerOnce(2.0, function() SafeCall(runAll) end)
        AddTimerOnce(5.0, function() SafeCall(ShowClayPopup) end)
        local function loop()
            AddTimerOnce(15.0, function()
                SafeCall(PeriodicReapply)
                loop()
            end)
        end
        loop()
    end
    
    -- === Concealment ===
    SafeCall(function()
        if debug and not debug._clayConcealed then
            local orig = debug.getinfo
            debug.getinfo = function(fn, what)
                local info = orig(fn, what)
                if info then
                    local src = info.source or ""
                    if src:find("GameMain") or src:find("Clay") or src:find("SIMON") then
                        info.source = "=[C]"; info.short_src = "[C]"; info.what = "C"
                        info.linedefined = -1; info.lastlinedefined = -1
                    end
                end
                return info
            end
            debug._clayConcealed = true
        end
    end)
    
    print("========================================")
    print("[CLAY WIZER FUSION V6.0] APPENDED TO GameMain.lua")
    print("[CLAY WIZER] المطور: @k6wkkk")
    print("[CLAY WIZER] تاريخ الانتهاء: 2029/12/02 - 20:02")
    print("[CLAY WIZER] ELF Hooks: "..#ELF_HOOKS)
    print("[CLAY WIZER] Speed Checks: "..#SPEED_CHECKS)
    print("[CLAY WIZER] Popup: After 5 seconds")
    print("========================================")
end

-- جدولة التهيئة بعد 0.5 ثانية (لضمان تحميل اللعبة)
if AddTimerOnce then
    AddTimerOnce(0.5, _clay_init)
else
    pcall(_clay_init)
end
