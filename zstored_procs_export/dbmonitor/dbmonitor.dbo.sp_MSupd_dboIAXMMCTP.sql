-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMMCTP

create procedure [sp_MSupd_dboIAXMMCTP]
  @c1 varchar(4) = NULL,
  @c2 varchar(256) = NULL,
  @c3 varchar(30) = NULL,
  @c4 varchar(8) = NULL,
  @c5 varchar(8) = NULL,
  @c6 numeric(6,0) = NULL,
  @c7 numeric(6,0) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(3) = NULL,
  @c10 varchar(8) = NULL,
  @c11 varchar(8) = NULL,
  @c12 numeric(6,0) = NULL,
  @c13 numeric(6,0) = NULL,
  @c14 varchar(1) = NULL,
  @c15 varchar(3) = NULL,
  @c16 varchar(8) = NULL,
  @c17 varchar(8) = NULL,
  @c18 numeric(6,0) = NULL,
  @c19 numeric(6,0) = NULL,
  @c20 varchar(1) = NULL,
  @c21 numeric(12,0) = NULL,
  @c22 numeric(6,0) = NULL,
  @c23 numeric(6,0) = NULL,
  @c24 varchar(10) = NULL,
  @c25 varchar(20) = NULL,
  @c26 varchar(20) = NULL,
  @c27 varchar(20) = NULL,
  @c28 varchar(20) = NULL,
  @c29 varchar(20) = NULL,
  @c30 varchar(20) = NULL,
  @c31 varchar(20) = NULL,
  @c32 varchar(20) = NULL,
  @c33 varchar(20) = NULL,
  @c34 varchar(20) = NULL,
  @c35 varchar(20) = NULL,
  @c36 varchar(20) = NULL,
  @c37 varchar(256) = NULL,
  @c38 varchar(1) = NULL,
  @c39 varchar(5) = NULL,
  @c40 varchar(2000) = NULL,
  @c41 varchar(2000) = NULL,
  @pkc1 varchar(4) = NULL,
  @bitmap binary(6)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMMCTP] set
  [IAXMT_TP] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXMT_TP] end,
  [IAXMT_TP_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXMT_TP_DC] end,
  [IAXMT_ENT_ID] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMT_ENT_ID] end,
  [IAXMT_ENT_TRM_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMT_ENT_TRM_ID] end,
  [IAXMT_ENT_FNC_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMT_ENT_FNC_ID] end,
  [IAXMT_ENT_DT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMT_ENT_DT] end,
  [IAXMT_ENT_TM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMT_ENT_TM] end,
  [IAXMT_ENT_MOD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMT_ENT_MOD] end,
  [IAXMT_AUT_ID1] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMT_AUT_ID1] end,
  [IAXMT_AUT_TRM1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMT_AUT_TRM1] end,
  [IAXMT_AUT_FNC1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMT_AUT_FNC1] end,
  [IAXMT_AUT_DT1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMT_AUT_DT1] end,
  [IAXMT_AUT_TM1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMT_AUT_TM1] end,
  [IAXMT_AUT_MOD1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXMT_AUT_MOD1] end,
  [IAXMT_AUT_ID2] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMT_AUT_ID2] end,
  [IAXMT_AUT_TRM2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXMT_AUT_TRM2] end,
  [IAXMT_AUT_FNC2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMT_AUT_FNC2] end,
  [IAXMT_AUT_DT2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMT_AUT_DT2] end,
  [IAXMT_AUT_TM2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXMT_AUT_TM2] end,
  [IAXMT_AUT_MOD2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXMT_AUT_MOD2] end,
  [IAXMT_TRANS_ID] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXMT_TRANS_ID] end,
  [IAXMT_EFF_DT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXMT_EFF_DT] end,
  [IAXMT_EFF_TM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMT_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ZS_SDAV] end,
  [ATTRIBUTE1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ATTRIBUTE1] end,
  [ATTRIBUTE2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ATTRIBUTE2] end,
  [ATTRIBUTE3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [ATTRIBUTE3] end,
  [ATTRIBUTE4] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ATTRIBUTE4] end,
  [ATTRIBUTE5] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ATTRIBUTE5] end,
  [ATTRIBUTE6] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [ATTRIBUTE6] end,
  [ATTRIBUTE7] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [ATTRIBUTE7] end,
  [ATTRIBUTE8] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [ATTRIBUTE8] end,
  [ATTRIBUTE9] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [ATTRIBUTE9] end,
  [ATTRIBUTE10] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [ATTRIBUTE10] end,
  [ATTRIBUTE11] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [ATTRIBUTE11] end,
  [ATTRIBUTE12] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [ATTRIBUTE12] end,
  [IAXMT_TP_DC2] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXMT_TP_DC2] end,
  [DEFUNCT] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [PROD_LIST] end   where [IAXMT_TP] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMT_TP] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCTP]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMMCTP] set
  [IAXMT_TP_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXMT_TP_DC] end,
  [IAXMT_ENT_ID] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXMT_ENT_ID] end,
  [IAXMT_ENT_TRM_ID] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXMT_ENT_TRM_ID] end,
  [IAXMT_ENT_FNC_ID] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXMT_ENT_FNC_ID] end,
  [IAXMT_ENT_DT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXMT_ENT_DT] end,
  [IAXMT_ENT_TM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXMT_ENT_TM] end,
  [IAXMT_ENT_MOD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXMT_ENT_MOD] end,
  [IAXMT_AUT_ID1] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXMT_AUT_ID1] end,
  [IAXMT_AUT_TRM1] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXMT_AUT_TRM1] end,
  [IAXMT_AUT_FNC1] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXMT_AUT_FNC1] end,
  [IAXMT_AUT_DT1] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXMT_AUT_DT1] end,
  [IAXMT_AUT_TM1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXMT_AUT_TM1] end,
  [IAXMT_AUT_MOD1] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXMT_AUT_MOD1] end,
  [IAXMT_AUT_ID2] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXMT_AUT_ID2] end,
  [IAXMT_AUT_TRM2] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXMT_AUT_TRM2] end,
  [IAXMT_AUT_FNC2] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXMT_AUT_FNC2] end,
  [IAXMT_AUT_DT2] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXMT_AUT_DT2] end,
  [IAXMT_AUT_TM2] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXMT_AUT_TM2] end,
  [IAXMT_AUT_MOD2] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXMT_AUT_MOD2] end,
  [IAXMT_TRANS_ID] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXMT_TRANS_ID] end,
  [IAXMT_EFF_DT] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXMT_EFF_DT] end,
  [IAXMT_EFF_TM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXMT_EFF_TM] end,
  [ZS_SDAV] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ZS_SDAV] end,
  [ATTRIBUTE1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ATTRIBUTE1] end,
  [ATTRIBUTE2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ATTRIBUTE2] end,
  [ATTRIBUTE3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [ATTRIBUTE3] end,
  [ATTRIBUTE4] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [ATTRIBUTE4] end,
  [ATTRIBUTE5] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [ATTRIBUTE5] end,
  [ATTRIBUTE6] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [ATTRIBUTE6] end,
  [ATTRIBUTE7] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [ATTRIBUTE7] end,
  [ATTRIBUTE8] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [ATTRIBUTE8] end,
  [ATTRIBUTE9] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [ATTRIBUTE9] end,
  [ATTRIBUTE10] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [ATTRIBUTE10] end,
  [ATTRIBUTE11] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [ATTRIBUTE11] end,
  [ATTRIBUTE12] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [ATTRIBUTE12] end,
  [IAXMT_TP_DC2] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXMT_TP_DC2] end,
  [DEFUNCT] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [PROD_LIST] end   where [IAXMT_TP] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXMT_TP] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMMCTP]', @param2=@primarykey_text   End
end 
end 
