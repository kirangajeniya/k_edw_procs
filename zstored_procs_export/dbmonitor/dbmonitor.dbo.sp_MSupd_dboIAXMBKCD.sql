-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMBKCD

create procedure [sp_MSupd_dboIAXMBKCD]
  @c1 varchar(3) = NULL,
  @c2 varchar(4) = NULL,
  @c3 varchar(12) = NULL,
  @c4 varchar(20) = NULL,
  @c5 varchar(8) = NULL,
  @c6 varchar(4) = NULL,
  @c7 varchar(40) = NULL,
  @c8 varchar(30) = NULL,
  @c9 varchar(8) = NULL,
  @c10 varchar(8) = NULL,
  @c11 numeric(6,0) = NULL,
  @c12 numeric(6,0) = NULL,
  @c13 varchar(1) = NULL,
  @c14 varchar(3) = NULL,
  @c15 varchar(8) = NULL,
  @c16 varchar(8) = NULL,
  @c17 numeric(6,0) = NULL,
  @c18 numeric(6,0) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(3) = NULL,
  @c21 varchar(8) = NULL,
  @c22 varchar(8) = NULL,
  @c23 numeric(6,0) = NULL,
  @c24 numeric(6,0) = NULL,
  @c25 varchar(1) = NULL,
  @c26 numeric(12,0) = NULL,
  @c27 numeric(6,0) = NULL,
  @c28 numeric(6,0) = NULL,
  @c29 varchar(10) = NULL,
  @c30 varchar(2000) = NULL,
  @c31 varchar(1) = NULL,
  @c32 varchar(5) = NULL,
  @c33 varchar(2000) = NULL,
  @c34 varchar(4) = NULL,
  @c35 varchar(20) = NULL,
  @pkc1 varchar(3) = NULL,
  @pkc2 varchar(4) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[IAXMBKCD] set
  [IAXBK_ID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXBK_ID] end,
  [IAXBK_ACC_CUR] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXBK_ACC_CUR] end,
  [IAXBK_ACC_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXBK_ACC_CD] end,
  [IAXBK_ACC_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXBK_ACC_NO] end,
  [IAXBK_GL_ACC_NO_MN] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXBK_GL_ACC_NO_MN] end,
  [IAXBK_GL_ACC_NO_SUB] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXBK_GL_ACC_NO_SUB] end,
  [IAXBK_DC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXBK_DC] end,
  [IAXBK_ENT_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXBK_ENT_ID] end,
  [IAXBK_ENT_TRM_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXBK_ENT_TRM_ID] end,
  [IAXBK_ENT_FNC_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXBK_ENT_FNC_ID] end,
  [IAXBK_ENT_DT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXBK_ENT_DT] end,
  [IAXBK_ENT_TM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXBK_ENT_TM] end,
  [IAXBK_ENT_MOD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXBK_ENT_MOD] end,
  [IAXBK_AUT_ID1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXBK_AUT_ID1] end,
  [IAXBK_AUT_TRM1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXBK_AUT_TRM1] end,
  [IAXBK_AUT_FNC1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXBK_AUT_FNC1] end,
  [IAXBK_AUT_DT1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXBK_AUT_DT1] end,
  [IAXBK_AUT_TM1] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXBK_AUT_TM1] end,
  [IAXBK_AUT_MOD1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXBK_AUT_MOD1] end,
  [IAXBK_AUT_ID2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXBK_AUT_ID2] end,
  [IAXBK_AUT_TRM2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXBK_AUT_TRM2] end,
  [IAXBK_AUT_FNC2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXBK_AUT_FNC2] end,
  [IAXBK_AUT_DT2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXBK_AUT_DT2] end,
  [IAXBK_AUT_TM2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXBK_AUT_TM2] end,
  [IAXBK_AUT_MOD2] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXBK_AUT_MOD2] end,
  [IAXBK_TRANS_ID] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXBK_TRANS_ID] end,
  [IAXBK_EFF_DT] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXBK_EFF_DT] end,
  [IAXBK_EFF_TM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXBK_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ZS_SDAV] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [GRP_LIST] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [PROD_LIST] end,
  [IAXBK_DOM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXBK_DOM] end,
  [IAXMBK_SWIFT_IFSC_CODE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXMBK_SWIFT_IFSC_CODE] end   where [IAXBK_ID] = @pkc1
  and [IAXBK_ACC_CUR] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXBK_ID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXBK_ACC_CUR] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMBKCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMBKCD] set
  [IAXBK_ACC_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXBK_ACC_CD] end,
  [IAXBK_ACC_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXBK_ACC_NO] end,
  [IAXBK_GL_ACC_NO_MN] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXBK_GL_ACC_NO_MN] end,
  [IAXBK_GL_ACC_NO_SUB] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXBK_GL_ACC_NO_SUB] end,
  [IAXBK_DC] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXBK_DC] end,
  [IAXBK_ENT_ID] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXBK_ENT_ID] end,
  [IAXBK_ENT_TRM_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXBK_ENT_TRM_ID] end,
  [IAXBK_ENT_FNC_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXBK_ENT_FNC_ID] end,
  [IAXBK_ENT_DT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXBK_ENT_DT] end,
  [IAXBK_ENT_TM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXBK_ENT_TM] end,
  [IAXBK_ENT_MOD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXBK_ENT_MOD] end,
  [IAXBK_AUT_ID1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXBK_AUT_ID1] end,
  [IAXBK_AUT_TRM1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXBK_AUT_TRM1] end,
  [IAXBK_AUT_FNC1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXBK_AUT_FNC1] end,
  [IAXBK_AUT_DT1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXBK_AUT_DT1] end,
  [IAXBK_AUT_TM1] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXBK_AUT_TM1] end,
  [IAXBK_AUT_MOD1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXBK_AUT_MOD1] end,
  [IAXBK_AUT_ID2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXBK_AUT_ID2] end,
  [IAXBK_AUT_TRM2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXBK_AUT_TRM2] end,
  [IAXBK_AUT_FNC2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXBK_AUT_FNC2] end,
  [IAXBK_AUT_DT2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXBK_AUT_DT2] end,
  [IAXBK_AUT_TM2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXBK_AUT_TM2] end,
  [IAXBK_AUT_MOD2] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXBK_AUT_MOD2] end,
  [IAXBK_TRANS_ID] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXBK_TRANS_ID] end,
  [IAXBK_EFF_DT] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXBK_EFF_DT] end,
  [IAXBK_EFF_TM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXBK_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ZS_SDAV] end,
  [GRP_LIST] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [GRP_LIST] end,
  [DEFUNCT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [PROD_LIST] end,
  [IAXBK_DOM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXBK_DOM] end,
  [IAXMBK_SWIFT_IFSC_CODE] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXMBK_SWIFT_IFSC_CODE] end   where [IAXBK_ID] = @pkc1
  and [IAXBK_ACC_CUR] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXBK_ID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAXBK_ACC_CUR] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMBKCD]', @param2=@primarykey_text   End
end 
end 
