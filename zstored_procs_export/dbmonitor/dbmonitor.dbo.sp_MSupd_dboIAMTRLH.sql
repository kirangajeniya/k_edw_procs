-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAMTRLH

create procedure [sp_MSupd_dboIAMTRLH]
  @c1 varchar(10) = NULL,
  @c2 numeric(6,0) = NULL,
  @c3 varchar(10) = NULL,
  @c4 varchar(30) = NULL,
  @c5 varchar(8) = NULL,
  @c6 varchar(5) = NULL,
  @c7 varchar(6) = NULL,
  @c8 varchar(4) = NULL,
  @c9 varchar(1) = NULL,
  @c10 varchar(34) = NULL,
  @c11 varchar(30) = NULL,
  @c12 numeric(6,0) = NULL,
  @c13 numeric(6,0) = NULL,
  @c14 numeric(21,6) = NULL,
  @c15 numeric(21,6) = NULL,
  @c16 numeric(6,0) = NULL,
  @c17 varchar(3) = NULL,
  @c18 varchar(1) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(4) = NULL,
  @c21 varchar(4) = NULL,
  @c22 varchar(10) = NULL,
  @c23 varchar(46) = NULL,
  @c24 numeric(6,0) = NULL,
  @pkc1 varchar(10) = NULL,
  @bitmap binary(3)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAMTRLH] set
  [IAMRH_ACT_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAMRH_ACT_NO] end,
  [IAMRH_CREATE_DATE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAMRH_CREATE_DATE] end,
  [IAMRH_CREATE_TIME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAMRH_CREATE_TIME] end,
  [IAMRH_OPR] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAMRH_OPR] end,
  [IAMRH_TERM] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAMRH_TERM] end,
  [IAMRH_LAST_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAMRH_LAST_SEQ] end,
  [IAMRH_GL_RUN_NO] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAMRH_GL_RUN_NO] end,
  [IAMRH_MODULE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAMRH_MODULE] end,
  [IAMRH_PACKAGE_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAMRH_PACKAGE_ID] end,
  [IAMRH_SOURCE_REF] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAMRH_SOURCE_REF] end,
  [IAMRH_DESC] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAMRH_DESC] end,
  [IAMRH_NO_DR] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAMRH_NO_DR] end,
  [IAMRH_NO_CR] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAMRH_NO_CR] end,
  [IAMRH_AMT_DR] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAMRH_AMT_DR] end,
  [IAMRH_AMT_CR] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAMRH_AMT_CR] end,
  [IAMRH_TRX_DATE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAMRH_TRX_DATE] end,
  [IAMRH_GL_PERIOD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAMRH_GL_PERIOD] end,
  [IAMRH_BATCH_FLAG] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAMRH_BATCH_FLAG] end,
  [IAMRH_POST_FLAG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAMRH_POST_FLAG] end,
  [IAMRH_ERR_CD] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAMRH_ERR_CD] end,
  [IAMRH_AC_YEAR] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAMRH_AC_YEAR] end,
  [IAMRH_VERSION] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAMRH_VERSION] end,
  [IAMRH_BACKWARD_REF] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAMRH_BACKWARD_REF] end,
  [IAMRH_DUE_DT] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAMRH_DUE_DT] end   where [IAMRH_ACT_NO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRH_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLH]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAMTRLH] set
  [IAMRH_CREATE_DATE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAMRH_CREATE_DATE] end,
  [IAMRH_CREATE_TIME] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAMRH_CREATE_TIME] end,
  [IAMRH_OPR] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAMRH_OPR] end,
  [IAMRH_TERM] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAMRH_TERM] end,
  [IAMRH_LAST_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAMRH_LAST_SEQ] end,
  [IAMRH_GL_RUN_NO] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAMRH_GL_RUN_NO] end,
  [IAMRH_MODULE] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAMRH_MODULE] end,
  [IAMRH_PACKAGE_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAMRH_PACKAGE_ID] end,
  [IAMRH_SOURCE_REF] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAMRH_SOURCE_REF] end,
  [IAMRH_DESC] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAMRH_DESC] end,
  [IAMRH_NO_DR] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAMRH_NO_DR] end,
  [IAMRH_NO_CR] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAMRH_NO_CR] end,
  [IAMRH_AMT_DR] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAMRH_AMT_DR] end,
  [IAMRH_AMT_CR] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAMRH_AMT_CR] end,
  [IAMRH_TRX_DATE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAMRH_TRX_DATE] end,
  [IAMRH_GL_PERIOD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAMRH_GL_PERIOD] end,
  [IAMRH_BATCH_FLAG] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAMRH_BATCH_FLAG] end,
  [IAMRH_POST_FLAG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAMRH_POST_FLAG] end,
  [IAMRH_ERR_CD] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAMRH_ERR_CD] end,
  [IAMRH_AC_YEAR] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAMRH_AC_YEAR] end,
  [IAMRH_VERSION] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAMRH_VERSION] end,
  [IAMRH_BACKWARD_REF] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAMRH_BACKWARD_REF] end,
  [IAMRH_DUE_DT] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAMRH_DUE_DT] end   where [IAMRH_ACT_NO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRH_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLH]', @param2=@primarykey_text   End
end 
end 
