-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMOCCP

create procedure [sp_MSupd_dboIAXMOCCP]
  @c1 varchar(8) = NULL,
  @c2 varchar(256) = NULL,
  @c3 varchar(20) = NULL,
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
  @c25 varchar(10) = NULL,
  @c26 varchar(1) = NULL,
  @c27 varchar(5) = NULL,
  @c28 varchar(2000) = NULL,
  @c29 varchar(2000) = NULL,
  @c30 varchar(256) = NULL,
  @pkc1 varchar(8) = NULL,
  @bitmap binary(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMOCCP] set
  [IAXOC_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXOC_CD] end,
  [IAXOC_CD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXOC_CD_DC] end,
  [IAXOC_CD_WARRANTY] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXOC_CD_WARRANTY] end,
  [IAXOC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXOC_ENT_ID] end,
  [IAXOC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXOC_ENT_TRM_ID] end,
  [IAXOC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXOC_ENT_FNC_ID] end,
  [IAXOC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXOC_ENT_DT] end,
  [IAXOC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXOC_ENT_TM] end,
  [IAXOC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXOC_ENT_MOD] end,
  [IAXOC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXOC_AUT_ID1] end,
  [IAXOC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXOC_AUT_TRM1] end,
  [IAXOC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXOC_AUT_FNC1] end,
  [IAXOC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXOC_AUT_DT1] end,
  [IAXOC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXOC_AUT_TM1] end,
  [IAXOC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXOC_AUT_MOD1] end,
  [IAXOC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXOC_AUT_ID2] end,
  [IAXOC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXOC_AUT_TRM2] end,
  [IAXOC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXOC_AUT_FNC2] end,
  [IAXOC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXOC_AUT_DT2] end,
  [IAXOC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXOC_AUT_TM2] end,
  [IAXOC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXOC_AUT_MOD2] end,
  [IAXOC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXOC_TRANS_ID] end,
  [IAXOC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXOC_EFF_DT] end,
  [IAXOC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXOC_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [PROD_LIST] end,
  [IAXOC_CD_DC2] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXOC_CD_DC2] end   where [IAXOC_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXOC_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMOCCP]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMOCCP] set
  [IAXOC_CD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXOC_CD_DC] end,
  [IAXOC_CD_WARRANTY] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXOC_CD_WARRANTY] end,
  [IAXOC_ENT_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXOC_ENT_ID] end,
  [IAXOC_ENT_TRM_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXOC_ENT_TRM_ID] end,
  [IAXOC_ENT_FNC_ID] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXOC_ENT_FNC_ID] end,
  [IAXOC_ENT_DT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXOC_ENT_DT] end,
  [IAXOC_ENT_TM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXOC_ENT_TM] end,
  [IAXOC_ENT_MOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXOC_ENT_MOD] end,
  [IAXOC_AUT_ID1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXOC_AUT_ID1] end,
  [IAXOC_AUT_TRM1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXOC_AUT_TRM1] end,
  [IAXOC_AUT_FNC1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXOC_AUT_FNC1] end,
  [IAXOC_AUT_DT1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXOC_AUT_DT1] end,
  [IAXOC_AUT_TM1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXOC_AUT_TM1] end,
  [IAXOC_AUT_MOD1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXOC_AUT_MOD1] end,
  [IAXOC_AUT_ID2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXOC_AUT_ID2] end,
  [IAXOC_AUT_TRM2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXOC_AUT_TRM2] end,
  [IAXOC_AUT_FNC2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXOC_AUT_FNC2] end,
  [IAXOC_AUT_DT2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXOC_AUT_DT2] end,
  [IAXOC_AUT_TM2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXOC_AUT_TM2] end,
  [IAXOC_AUT_MOD2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXOC_AUT_MOD2] end,
  [IAXOC_TRANS_ID] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXOC_TRANS_ID] end,
  [IAXOC_EFF_DT] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXOC_EFF_DT] end,
  [IAXOC_EFF_TM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXOC_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ZS_SDAV] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [PROD_LIST] end,
  [IAXOC_CD_DC2] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXOC_CD_DC2] end   where [IAXOC_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXOC_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMOCCP]', @param2=@primarykey_text   End
end 
end 
