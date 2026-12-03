-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboICLMCLCD

create procedure [sp_MSupd_dboICLMCLCD]
  @c1 varchar(6) = NULL,
  @c2 varchar(120) = NULL,
  @c3 varchar(1) = NULL,
  @c4 varchar(3) = NULL,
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
  @c25 numeric(1,0) = NULL,
  @c26 varchar(1) = NULL,
  @c27 varchar(2) = NULL,
  @c28 varchar(10) = NULL,
  @c29 varchar(1) = NULL,
  @c30 varchar(5) = NULL,
  @c31 varchar(2000) = NULL,
  @c32 varchar(2000) = NULL,
  @pkc1 varchar(6) = NULL,
  @bitmap binary(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[ICLMCLCD] set
  [ICLCC_CLM_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [ICLCC_CLM_CD] end,
  [ICLCC_CLM_CD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [ICLCC_CLM_CD_DC] end,
  [ICLCC_CLM_CD_TP] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [ICLCC_CLM_CD_TP] end,
  [ICLCC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ICLCC_ENT_ID] end,
  [ICLCC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ICLCC_ENT_TRM_ID] end,
  [ICLCC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ICLCC_ENT_FNC_ID] end,
  [ICLCC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [ICLCC_ENT_DT] end,
  [ICLCC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ICLCC_ENT_TM] end,
  [ICLCC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ICLCC_ENT_MOD] end,
  [ICLCC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [ICLCC_AUT_ID1] end,
  [ICLCC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [ICLCC_AUT_TRM1] end,
  [ICLCC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [ICLCC_AUT_FNC1] end,
  [ICLCC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ICLCC_AUT_DT1] end,
  [ICLCC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ICLCC_AUT_TM1] end,
  [ICLCC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [ICLCC_AUT_MOD1] end,
  [ICLCC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [ICLCC_AUT_ID2] end,
  [ICLCC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [ICLCC_AUT_TRM2] end,
  [ICLCC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [ICLCC_AUT_FNC2] end,
  [ICLCC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [ICLCC_AUT_DT2] end,
  [ICLCC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [ICLCC_AUT_TM2] end,
  [ICLCC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [ICLCC_AUT_MOD2] end,
  [ICLCC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ICLCC_TRANS_ID] end,
  [ICLCC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [ICLCC_EFF_DT] end,
  [ICLCC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ICLCC_EFF_TM] end,
  [ICLCC_GNRPT_BSK_NO] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ICLCC_GNRPT_BSK_NO] end,
  [ICLCC_GST_FLG] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ICLCC_GST_FLG] end,
  [ICLCC_CSPL_TAG] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [ICLCC_CSPL_TAG] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PROD_LIST] end   where [ICLCC_CLM_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[ICLCC_CLM_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[ICLMCLCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[ICLMCLCD] set
  [ICLCC_CLM_CD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [ICLCC_CLM_CD_DC] end,
  [ICLCC_CLM_CD_TP] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [ICLCC_CLM_CD_TP] end,
  [ICLCC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [ICLCC_ENT_ID] end,
  [ICLCC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [ICLCC_ENT_TRM_ID] end,
  [ICLCC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [ICLCC_ENT_FNC_ID] end,
  [ICLCC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [ICLCC_ENT_DT] end,
  [ICLCC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [ICLCC_ENT_TM] end,
  [ICLCC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [ICLCC_ENT_MOD] end,
  [ICLCC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [ICLCC_AUT_ID1] end,
  [ICLCC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [ICLCC_AUT_TRM1] end,
  [ICLCC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [ICLCC_AUT_FNC1] end,
  [ICLCC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [ICLCC_AUT_DT1] end,
  [ICLCC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [ICLCC_AUT_TM1] end,
  [ICLCC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [ICLCC_AUT_MOD1] end,
  [ICLCC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [ICLCC_AUT_ID2] end,
  [ICLCC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [ICLCC_AUT_TRM2] end,
  [ICLCC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [ICLCC_AUT_FNC2] end,
  [ICLCC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [ICLCC_AUT_DT2] end,
  [ICLCC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [ICLCC_AUT_TM2] end,
  [ICLCC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [ICLCC_AUT_MOD2] end,
  [ICLCC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ICLCC_TRANS_ID] end,
  [ICLCC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [ICLCC_EFF_DT] end,
  [ICLCC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ICLCC_EFF_TM] end,
  [ICLCC_GNRPT_BSK_NO] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ICLCC_GNRPT_BSK_NO] end,
  [ICLCC_GST_FLG] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ICLCC_GST_FLG] end,
  [ICLCC_CSPL_TAG] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [ICLCC_CSPL_TAG] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [PROD_LIST] end   where [ICLCC_CLM_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[ICLCC_CLM_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[ICLMCLCD]', @param2=@primarykey_text   End
end 
end 
