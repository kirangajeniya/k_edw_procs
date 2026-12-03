-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMMODL

create procedure [sp_MSupd_dboIAXMMODL]
  @c1 varchar(20) = NULL,
  @c2 varchar(256) = NULL,
  @c3 varchar(16) = NULL,
  @c4 varchar(16) = NULL,
  @c5 varchar(4) = NULL,
  @c6 numeric(3,0) = NULL,
  @c7 numeric(4,0) = NULL,
  @c8 varchar(4) = NULL,
  @c9 varchar(12) = NULL,
  @c10 numeric(5,2) = NULL,
  @c11 varchar(4) = NULL,
  @c12 varchar(12) = NULL,
  @c13 varchar(4) = NULL,
  @c14 varchar(10) = NULL,
  @c15 varchar(1) = NULL,
  @c16 varchar(20) = NULL,
  @c17 varchar(64) = NULL,
  @c18 varchar(1) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(5) = NULL,
  @c21 varchar(2000) = NULL,
  @c22 varchar(2000) = NULL,
  @c23 varchar(256) = NULL,
  @c24 varchar(4) = NULL,
  @pkc1 varchar(20) = NULL,
  @bitmap binary(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMMODL] set
  [IAXMD_MODEL] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXMD_MODEL] end,
  [IAXMD_MODEL_DESC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXMD_MODEL_DESC] end,
  [IAXMD_MAKE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMD_MAKE] end,
  [IAXMD_BODY_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMD_BODY_TP] end,
  [IAXMD_VEH_CL] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMD_VEH_CL] end,
  [IAXMD_SEAT_CAP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMD_SEAT_CAP] end,
  [IAXMD_CAP_CC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMD_CAP_CC] end,
  [IAXMD_CAP_UOM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMD_CAP_UOM] end,
  [IAXMD_CAP_FAC] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMD_CAP_FAC] end,
  [IAXMD_GVW_TON] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMD_GVW_TON] end,
  [IAXMD_GVW_UOM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMD_GVW_UOM] end,
  [IAXMD_GVW_FAC] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMD_GVW_FAC] end,
  [IAXMD_AOA_STAT_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMD_AOA_STAT_CD] end,
  [ZS_SDAV] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ZS_SDAV] end,
  [IAXMD_AIRBAG_FLG] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMD_AIRBAG_FLG] end,
  [IACOD_USER_MODEL] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IACOD_USER_MODEL] end,
  [IAXMD_OTHER_FLG] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMD_OTHER_FLG] end,
  [IAXMD_OBSOLETE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMD_OBSOLETE] end,
  [DEFUNCT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [PROD_LIST] end,
  [IAXMD_MODEL_DESC2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMD_MODEL_DESC2] end,
  [IAXMD_MODEL_YEAR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXMD_MODEL_YEAR] end   where [IAXMD_MODEL] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMD_MODEL] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMODL]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMMODL] set
  [IAXMD_MODEL_DESC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXMD_MODEL_DESC] end,
  [IAXMD_MAKE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMD_MAKE] end,
  [IAXMD_BODY_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMD_BODY_TP] end,
  [IAXMD_VEH_CL] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMD_VEH_CL] end,
  [IAXMD_SEAT_CAP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMD_SEAT_CAP] end,
  [IAXMD_CAP_CC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMD_CAP_CC] end,
  [IAXMD_CAP_UOM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMD_CAP_UOM] end,
  [IAXMD_CAP_FAC] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMD_CAP_FAC] end,
  [IAXMD_GVW_TON] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMD_GVW_TON] end,
  [IAXMD_GVW_UOM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMD_GVW_UOM] end,
  [IAXMD_GVW_FAC] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMD_GVW_FAC] end,
  [IAXMD_AOA_STAT_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMD_AOA_STAT_CD] end,
  [ZS_SDAV] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ZS_SDAV] end,
  [IAXMD_AIRBAG_FLG] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMD_AIRBAG_FLG] end,
  [IACOD_USER_MODEL] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IACOD_USER_MODEL] end,
  [IAXMD_OTHER_FLG] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMD_OTHER_FLG] end,
  [IAXMD_OBSOLETE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMD_OBSOLETE] end,
  [DEFUNCT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [PROD_LIST] end,
  [IAXMD_MODEL_DESC2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMD_MODEL_DESC2] end,
  [IAXMD_MODEL_YEAR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXMD_MODEL_YEAR] end   where [IAXMD_MODEL] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMD_MODEL] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMODL]', @param2=@primarykey_text   End
end 
end 
