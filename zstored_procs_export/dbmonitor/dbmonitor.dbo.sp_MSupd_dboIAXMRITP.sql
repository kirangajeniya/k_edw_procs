-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMRITP

create procedure [sp_MSupd_dboIAXMRITP]
  @c1 varchar(2) = NULL,
  @c2 varchar(30) = NULL,
  @c3 varchar(1) = NULL,
  @c4 varchar(1) = NULL,
  @c5 varchar(1) = NULL,
  @c6 varchar(30) = NULL,
  @c7 varchar(8) = NULL,
  @c8 varchar(8) = NULL,
  @c9 numeric(6,0) = NULL,
  @c10 numeric(6,0) = NULL,
  @c11 varchar(1) = NULL,
  @c12 varchar(3) = NULL,
  @c13 varchar(8) = NULL,
  @c14 varchar(8) = NULL,
  @c15 numeric(6,0) = NULL,
  @c16 numeric(6,0) = NULL,
  @c17 varchar(1) = NULL,
  @c18 varchar(3) = NULL,
  @c19 varchar(8) = NULL,
  @c20 varchar(8) = NULL,
  @c21 numeric(6,0) = NULL,
  @c22 numeric(6,0) = NULL,
  @c23 varchar(1) = NULL,
  @c24 numeric(12,0) = NULL,
  @c25 numeric(6,0) = NULL,
  @c26 numeric(6,0) = NULL,
  @c27 varchar(1) = NULL,
  @c28 varchar(1) = NULL,
  @c29 varchar(1) = NULL,
  @c30 numeric(1,0) = NULL,
  @c31 varchar(10) = NULL,
  @c32 varchar(5) = NULL,
  @c33 varchar(1) = NULL,
  @c34 varchar(2000) = NULL,
  @c35 varchar(2000) = NULL,
  @pkc1 varchar(2) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMRITP] set
  [IAXRT_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXRT_CD] end,
  [IAXRT_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXRT_DC] end,
  [IAXRT_TTY_FAC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXRT_TTY_FAC] end,
  [IAXRT_BORD_PRT_IND] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXRT_BORD_PRT_IND] end,
  [IAXRT_CAT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXRT_CAT] end,
  [IAXRT_ENT_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXRT_ENT_ID] end,
  [IAXRT_ENT_TRM_ID] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXRT_ENT_TRM_ID] end,
  [IAXRT_ENT_FNC_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXRT_ENT_FNC_ID] end,
  [IAXRT_ENT_DT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXRT_ENT_DT] end,
  [IAXRT_ENT_TM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXRT_ENT_TM] end,
  [IAXRT_ENT_MOD] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXRT_ENT_MOD] end,
  [IAXRT_AUT_ID1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXRT_AUT_ID1] end,
  [IAXRT_AUT_TRM1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXRT_AUT_TRM1] end,
  [IAXRT_AUT_FNC1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXRT_AUT_FNC1] end,
  [IAXRT_AUT_DT1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXRT_AUT_DT1] end,
  [IAXRT_AUT_TM1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXRT_AUT_TM1] end,
  [IAXRT_AUT_MOD1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXRT_AUT_MOD1] end,
  [IAXRT_AUT_ID2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXRT_AUT_ID2] end,
  [IAXRT_AUT_TRM2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXRT_AUT_TRM2] end,
  [IAXRT_AUT_FNC2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXRT_AUT_FNC2] end,
  [IAXRT_AUT_DT2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXRT_AUT_DT2] end,
  [IAXRT_AUT_TM2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXRT_AUT_TM2] end,
  [IAXRT_AUT_MOD2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXRT_AUT_MOD2] end,
  [IAXRT_TRANS_ID] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXRT_TRANS_ID] end,
  [IAXRT_EFF_DT] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXRT_EFF_DT] end,
  [IAXRT_EFF_TM] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXRT_EFF_TM] end,
  [IAXRT_SUB_CD3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXRT_SUB_CD3] end,
  [IAXRT_SUB_CD4] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXRT_SUB_CD4] end,
  [IAXRT_SUB_CD5] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXRT_SUB_CD5] end,
  [IAXRT_GNRPT_BSK_NO] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXRT_GNRPT_BSK_NO] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [ZS_SDAV] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [HASALLOW] end,
  [DEFUNCT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [DEFUNCT] end,
  [GRP_LIST] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [PROD_LIST] end   where [IAXRT_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXRT_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMRITP]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMRITP] set
  [IAXRT_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXRT_DC] end,
  [IAXRT_TTY_FAC] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXRT_TTY_FAC] end,
  [IAXRT_BORD_PRT_IND] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXRT_BORD_PRT_IND] end,
  [IAXRT_CAT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXRT_CAT] end,
  [IAXRT_ENT_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXRT_ENT_ID] end,
  [IAXRT_ENT_TRM_ID] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXRT_ENT_TRM_ID] end,
  [IAXRT_ENT_FNC_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXRT_ENT_FNC_ID] end,
  [IAXRT_ENT_DT] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXRT_ENT_DT] end,
  [IAXRT_ENT_TM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXRT_ENT_TM] end,
  [IAXRT_ENT_MOD] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXRT_ENT_MOD] end,
  [IAXRT_AUT_ID1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXRT_AUT_ID1] end,
  [IAXRT_AUT_TRM1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXRT_AUT_TRM1] end,
  [IAXRT_AUT_FNC1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXRT_AUT_FNC1] end,
  [IAXRT_AUT_DT1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXRT_AUT_DT1] end,
  [IAXRT_AUT_TM1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXRT_AUT_TM1] end,
  [IAXRT_AUT_MOD1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXRT_AUT_MOD1] end,
  [IAXRT_AUT_ID2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXRT_AUT_ID2] end,
  [IAXRT_AUT_TRM2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXRT_AUT_TRM2] end,
  [IAXRT_AUT_FNC2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXRT_AUT_FNC2] end,
  [IAXRT_AUT_DT2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXRT_AUT_DT2] end,
  [IAXRT_AUT_TM2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXRT_AUT_TM2] end,
  [IAXRT_AUT_MOD2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXRT_AUT_MOD2] end,
  [IAXRT_TRANS_ID] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXRT_TRANS_ID] end,
  [IAXRT_EFF_DT] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXRT_EFF_DT] end,
  [IAXRT_EFF_TM] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXRT_EFF_TM] end,
  [IAXRT_SUB_CD3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXRT_SUB_CD3] end,
  [IAXRT_SUB_CD4] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXRT_SUB_CD4] end,
  [IAXRT_SUB_CD5] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXRT_SUB_CD5] end,
  [IAXRT_GNRPT_BSK_NO] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXRT_GNRPT_BSK_NO] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [ZS_SDAV] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [HASALLOW] end,
  [DEFUNCT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [DEFUNCT] end,
  [GRP_LIST] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [PROD_LIST] end   where [IAXRT_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXRT_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMRITP]', @param2=@primarykey_text   End
end 
end 
