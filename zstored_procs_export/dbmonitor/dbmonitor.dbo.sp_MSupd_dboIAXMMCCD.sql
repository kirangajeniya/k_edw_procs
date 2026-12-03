-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMMCCD

create procedure [sp_MSupd_dboIAXMMCCD]
  @c1 varchar(4) = NULL,
  @c2 varchar(4) = NULL,
  @c3 varchar(256) = NULL,
  @c4 varchar(30) = NULL,
  @c5 varchar(8) = NULL,
  @c6 varchar(8) = NULL,
  @c7 numeric(6,0) = NULL,
  @c8 numeric(6,0) = NULL,
  @c9 varchar(1) = NULL,
  @c10 varchar(3) = NULL,
  @c11 varchar(8) = NULL,
  @c12 varchar(8) = NULL,
  @c13 numeric(6,0) = NULL,
  @c14 numeric(6,0) = NULL,
  @c15 varchar(1) = NULL,
  @c16 varchar(3) = NULL,
  @c17 varchar(8) = NULL,
  @c18 varchar(8) = NULL,
  @c19 numeric(6,0) = NULL,
  @c20 numeric(6,0) = NULL,
  @c21 varchar(1) = NULL,
  @c22 numeric(12,0) = NULL,
  @c23 numeric(6,0) = NULL,
  @c24 numeric(6,0) = NULL,
  @c25 varchar(120) = NULL,
  @c26 varchar(120) = NULL,
  @c27 varchar(120) = NULL,
  @c28 numeric(12,8) = NULL,
  @c29 varchar(10) = NULL,
  @c30 varchar(1) = NULL,
  @c31 varchar(5) = NULL,
  @c32 varchar(2000) = NULL,
  @c33 varchar(2000) = NULL,
  @c34 varchar(256) = NULL,
  @c35 varchar(120) = NULL,
  @c36 varchar(120) = NULL,
  @pkc1 varchar(4) = NULL,
  @pkc2 varchar(4) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[IAXMMCCD] set
  [IAXMC_TP] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXMC_TP] end,
  [IAXMC_CD] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXMC_CD] end,
  [IAXMC_CD_DC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMC_CD_DC] end,
  [IAXMC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMC_ENT_ID] end,
  [IAXMC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMC_ENT_TRM_ID] end,
  [IAXMC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMC_ENT_FNC_ID] end,
  [IAXMC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMC_ENT_DT] end,
  [IAXMC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMC_ENT_TM] end,
  [IAXMC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMC_ENT_MOD] end,
  [IAXMC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMC_AUT_ID1] end,
  [IAXMC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMC_AUT_TRM1] end,
  [IAXMC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMC_AUT_FNC1] end,
  [IAXMC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMC_AUT_DT1] end,
  [IAXMC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXMC_AUT_TM1] end,
  [IAXMC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMC_AUT_MOD1] end,
  [IAXMC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXMC_AUT_ID2] end,
  [IAXMC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMC_AUT_TRM2] end,
  [IAXMC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMC_AUT_FNC2] end,
  [IAXMC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXMC_AUT_DT2] end,
  [IAXMC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXMC_AUT_TM2] end,
  [IAXMC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXMC_AUT_MOD2] end,
  [IAXMC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXMC_TRANS_ID] end,
  [IAXMC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMC_EFF_DT] end,
  [IAXMC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXMC_EFF_TM] end,
  [IAXMC_SUB_CD3] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXMC_SUB_CD3] end,
  [IAXMC_SUB_CD4] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXMC_SUB_CD4] end,
  [IAXMC_SUB_CD5] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXMC_SUB_CD5] end,
  [IAXMC_SUB_RATE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXMC_SUB_RATE] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [PROD_LIST] end,
  [IAXMC_CD_DC2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXMC_CD_DC2] end,
  [IAXMC_SUB_CD1] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXMC_SUB_CD1] end,
  [IAXMC_SUB_CD2] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXMC_SUB_CD2] end   where [IAXMC_TP] = @pkc1
  and [IAXMC_CD] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMC_TP] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXMC_CD] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMMCCD] set
  [IAXMC_CD_DC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMC_CD_DC] end,
  [IAXMC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMC_ENT_ID] end,
  [IAXMC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMC_ENT_TRM_ID] end,
  [IAXMC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMC_ENT_FNC_ID] end,
  [IAXMC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMC_ENT_DT] end,
  [IAXMC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMC_ENT_TM] end,
  [IAXMC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMC_ENT_MOD] end,
  [IAXMC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMC_AUT_ID1] end,
  [IAXMC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMC_AUT_TRM1] end,
  [IAXMC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMC_AUT_FNC1] end,
  [IAXMC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMC_AUT_DT1] end,
  [IAXMC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXMC_AUT_TM1] end,
  [IAXMC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMC_AUT_MOD1] end,
  [IAXMC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXMC_AUT_ID2] end,
  [IAXMC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMC_AUT_TRM2] end,
  [IAXMC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMC_AUT_FNC2] end,
  [IAXMC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXMC_AUT_DT2] end,
  [IAXMC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXMC_AUT_TM2] end,
  [IAXMC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXMC_AUT_MOD2] end,
  [IAXMC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXMC_TRANS_ID] end,
  [IAXMC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMC_EFF_DT] end,
  [IAXMC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXMC_EFF_TM] end,
  [IAXMC_SUB_CD3] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXMC_SUB_CD3] end,
  [IAXMC_SUB_CD4] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXMC_SUB_CD4] end,
  [IAXMC_SUB_CD5] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXMC_SUB_CD5] end,
  [IAXMC_SUB_RATE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXMC_SUB_RATE] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [PROD_LIST] end,
  [IAXMC_CD_DC2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXMC_CD_DC2] end,
  [IAXMC_SUB_CD1] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXMC_SUB_CD1] end,
  [IAXMC_SUB_CD2] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXMC_SUB_CD2] end   where [IAXMC_TP] = @pkc1
  and [IAXMC_CD] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMC_TP] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXMC_CD] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCCD]', @param2=@primarykey_text   End
end 
end 
