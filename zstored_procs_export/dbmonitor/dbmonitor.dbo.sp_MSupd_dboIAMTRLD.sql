-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAMTRLD

create procedure [sp_MSupd_dboIAMTRLD]
  @c1 varchar(10) = NULL,
  @c2 varchar(5) = NULL,
  @c3 varchar(5) = NULL,
  @c4 varchar(4) = NULL,
  @c5 varchar(4) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 numeric(12,6) = NULL,
  @c8 numeric(17,2) = NULL,
  @c9 varchar(1) = NULL,
  @c10 varchar(4) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 varchar(10) = NULL,
  @c13 varchar(10) = NULL,
  @c14 varchar(5) = NULL,
  @c15 varchar(5) = NULL,
  @c16 varchar(5) = NULL,
  @c17 varchar(5) = NULL,
  @c18 varchar(20) = NULL,
  @c19 varchar(5) = NULL,
  @c20 varchar(27) = NULL,
  @c21 varchar(2) = NULL,
  @c22 varchar(4) = NULL,
  @c23 varchar(4) = NULL,
  @c24 varchar(4) = NULL,
  @c25 varchar(4) = NULL,
  @c26 varchar(4) = NULL,
  @c27 varchar(1) = NULL,
  @c28 varchar(6) = NULL,
  @c29 varchar(5) = NULL,
  @c30 varchar(4) = NULL,
  @c31 varchar(2) = NULL,
  @c32 varchar(1) = NULL,
  @c33 varchar(1) = NULL,
  @c34 varchar(1) = NULL,
  @c35 varchar(10) = NULL,
  @c36 varchar(2) = NULL,
  @c37 varchar(50) = NULL,
  @c38 varchar(1) = NULL,
  @c39 varchar(3) = NULL,
  @c40 varchar(3) = NULL,
  @pkc1 varchar(10) = NULL,
  @pkc2 varchar(5) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2)  begin 
update [FGEN_SG].[IAMTRLD] set
  [IAMRD_ACT_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAMRD_ACT_NO] end,
  [IAMRD_SEQ] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAMRD_SEQ] end,
  [IAMRD_HOA] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAMRD_HOA] end,
  [IAMRD_TRAX_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAMRD_TRAX_TP] end,
  [IAMRD_ORG_CURR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAMRD_ORG_CURR] end,
  [IAMRD_ORG_AMT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAMRD_ORG_AMT] end,
  [IAMRD_CURR_RT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAMRD_CURR_RT] end,
  [IAMRD_BASE_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAMRD_BASE_AMT] end,
  [IAMRD_DC_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAMRD_DC_IND] end,
  [IAMRD_GL_CURR] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAMRD_GL_CURR] end,
  [IAMRD_GL_AMT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAMRD_GL_AMT] end,
  [IAMRD_GL_AC_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAMRD_GL_AC_CD] end,
  [IAMRD_T1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAMRD_T1] end,
  [IAMRD_T2] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAMRD_T2] end,
  [IAMRD_T3] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAMRD_T3] end,
  [IAMRD_T4] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAMRD_T4] end,
  [IAMRD_T5] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAMRD_T5] end,
  [IAMRD_COMMENTS] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAMRD_COMMENTS] end,
  [IAMRD_T6] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAMRD_T6] end,
  [IAMRD_KEY] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAMRD_KEY] end,
  [IAMRD_RI_TP] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAMRD_RI_TP] end,
  [IAMRD_BUS_TP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAMRD_BUS_TP] end,
  [IAMRD_DOM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAMRD_DOM] end,
  [IAMRD_UWYR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAMRD_UWYR] end,
  [IAMRD_PRD_CD] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAMRD_PRD_CD] end,
  [IAMRD_ACC_YR] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAMRD_ACC_YR] end,
  [IAMRD_TEM_BUS3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAMRD_TEM_BUS3] end,
  [IAMRD_COV_CD] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAMRD_COV_CD] end,
  [IAMRD_T0] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAMRD_T0] end,
  [IAMRD_LOSS_YR] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAMRD_LOSS_YR] end,
  [IAMRD_BR_CD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAMRD_BR_CD] end,
  [IAMRD_GL_CAT_CD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAMRD_GL_CAT_CD] end,
  [IAMRD_CLI_TYPE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAMRD_CLI_TYPE] end,
  [IAMRD_AGE_BAND] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAMRD_AGE_BAND] end,
  [IAMRD_VERSION] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAMRD_VERSION] end,
  [IAMRD_ENDT_TP] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAMRD_ENDT_TP] end,
  [IAMRD_BACKWARD_REF] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAMRD_BACKWARD_REF] end,
  [IAMRD_TAX_TP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAMRD_TAX_TP] end,
  [IAMRD_BANK_CD] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAMRD_BANK_CD] end,
  [IAMRD_GL_PERIOD] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAMRD_GL_PERIOD] end   where [IAMRD_ACT_NO] = @pkc1
  and [IAMRD_SEQ] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRD_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAMRD_SEQ] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAMTRLD] set
  [IAMRD_HOA] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAMRD_HOA] end,
  [IAMRD_TRAX_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAMRD_TRAX_TP] end,
  [IAMRD_ORG_CURR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAMRD_ORG_CURR] end,
  [IAMRD_ORG_AMT] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAMRD_ORG_AMT] end,
  [IAMRD_CURR_RT] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAMRD_CURR_RT] end,
  [IAMRD_BASE_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAMRD_BASE_AMT] end,
  [IAMRD_DC_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAMRD_DC_IND] end,
  [IAMRD_GL_CURR] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAMRD_GL_CURR] end,
  [IAMRD_GL_AMT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAMRD_GL_AMT] end,
  [IAMRD_GL_AC_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAMRD_GL_AC_CD] end,
  [IAMRD_T1] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAMRD_T1] end,
  [IAMRD_T2] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAMRD_T2] end,
  [IAMRD_T3] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAMRD_T3] end,
  [IAMRD_T4] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAMRD_T4] end,
  [IAMRD_T5] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAMRD_T5] end,
  [IAMRD_COMMENTS] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAMRD_COMMENTS] end,
  [IAMRD_T6] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAMRD_T6] end,
  [IAMRD_KEY] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAMRD_KEY] end,
  [IAMRD_RI_TP] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAMRD_RI_TP] end,
  [IAMRD_BUS_TP] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAMRD_BUS_TP] end,
  [IAMRD_DOM] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAMRD_DOM] end,
  [IAMRD_UWYR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAMRD_UWYR] end,
  [IAMRD_PRD_CD] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAMRD_PRD_CD] end,
  [IAMRD_ACC_YR] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAMRD_ACC_YR] end,
  [IAMRD_TEM_BUS3] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAMRD_TEM_BUS3] end,
  [IAMRD_COV_CD] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAMRD_COV_CD] end,
  [IAMRD_T0] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAMRD_T0] end,
  [IAMRD_LOSS_YR] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAMRD_LOSS_YR] end,
  [IAMRD_BR_CD] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAMRD_BR_CD] end,
  [IAMRD_GL_CAT_CD] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAMRD_GL_CAT_CD] end,
  [IAMRD_CLI_TYPE] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAMRD_CLI_TYPE] end,
  [IAMRD_AGE_BAND] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAMRD_AGE_BAND] end,
  [IAMRD_VERSION] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAMRD_VERSION] end,
  [IAMRD_ENDT_TP] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAMRD_ENDT_TP] end,
  [IAMRD_BACKWARD_REF] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAMRD_BACKWARD_REF] end,
  [IAMRD_TAX_TP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAMRD_TAX_TP] end,
  [IAMRD_BANK_CD] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAMRD_BANK_CD] end,
  [IAMRD_GL_PERIOD] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAMRD_GL_PERIOD] end   where [IAMRD_ACT_NO] = @pkc1
  and [IAMRD_SEQ] = @pkc2
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAMRD_ACT_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IAMRD_SEQ] = ' + convert(nvarchar(100),@pkc2,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAMTRLD]', @param2=@primarykey_text   End
end 
end 
