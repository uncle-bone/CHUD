local AddonName,SAO=...
local Module="overlay"
-- WildCHUD 0.2.11: WildCHUD already draws Druid and Shaman Clearcasting itself (hud.cc brackets, or Plain's icon).
-- The bundled SpellActivationOverlay must not draw its own Clearcasting overlay at the same time.
local OWN_CC_SPELL={ DRUID=16870, SHAMAN=16246 }
function SAO:OwnsClearcastingOverlay(spellID)
if type(spellID)~='number' or _G.WildCHUDSAOExternal then
return false
end
local _,class=UnitClass("player")
if OWN_CC_SPELL[class]~=spellID then
return false
end
local db=type(WildCHUDDB)=='table' and WildCHUDDB[class]
return type(db)=='table' and db.overlay~=false
end
function SAO:SyncOwnClearcastingOverlay(buffID,owned)
if type(buffID)~='number' or _G.WildCHUDSAOExternal then
return
end
self:ForEachBucket(function(bucket)
if bucket.spellID==buffID then
bucket:checkOption()
end
end)
if owned and self.Frame and self.HideOverlays then
self.HideOverlays(self.Frame,buffID)
end
end
function SAO:IsOverlayDiscardedByOption(auraID,optionIndex,optionAnyStacks)
if (not WildCHUDSADB)then
return false
end
if self:OwnsClearcastingOverlay(auraID)then
return true
end
if (WildCHUDSADB.alert and not WildCHUDSADB.alert.enabled)then
return true
end
local overlayOptions=self:GetOverlayOptions(auraID)
if (not overlayOptions)then
return false
end
if optionIndex and type(overlayOptions[optionIndex])~='nil' then
return not overlayOptions[optionIndex]
elseif optionAnyStacks and type(overlayOptions[optionAnyStacks])~='nil' then
return not overlayOptions[optionAnyStacks]
end
return false
end
function SAO.ActivateOverlay(self,hashData,spellID,texture,positions,scale,r,g,b,a,autoPulse,forcePulsePlay,endTime,combatOnly,extra)
if (texture)then
if type(hashData)=='number' then
local stacks=hashData
local fallbackAny=stacks > 0 and 0 or nil
if self:IsOverlayDiscardedByOption(spellID,stacks,fallbackAny)then
return
end
elseif type(hashData)=='table' then
local optionIndex,optionAnyStacks=hashData.optionIndex,hashData.optionAnyStacks
if self:IsOverlayDiscardedByOption(spellID,optionIndex,optionAnyStacks)then
return
end
else
SAO:Warn(Module, "Unknown overlay hash-data type '"..type(hashData).."'")
end
if (type(forcePulsePlay)=='table')then
forcePulsePlay=false
end
if (type(autoPulse)=='function')then
autoPulse=autoPulse(self)
end
if (type(forcePulsePlay)=='function')then
forcePulsePlay=forcePulsePlay(self)
end
if (type(texture)=='function')then
texture=texture(self)
end
endTime=self:GetSpellEndTime(spellID,endTime,extra)
self.ShowAllOverlays(self.Frame,spellID,texture,positions,scale,r,g,b,a,autoPulse,forcePulsePlay,endTime,combatOnly,extra)
end
end
function SAO:DeactivateOverlay(spellID)
self.HideOverlays(self.Frame,spellID)
end
function SAO:RefreshOverlayTimer(spellID,endTime,extra)
endTime=self:GetSpellEndTime(spellID,endTime,extra)
if (endTime)then
self.SetOverlayTimer(self.Frame,spellID,endTime)
end
end
