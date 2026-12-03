-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboPARTY_ACCNT_HIST

create procedure [sp_MSupd_dboPARTY_ACCNT_HIST]
  @c1 varchar(12) = NULL,
  @c2 numeric(4,0) = NULL,
  @c3 varchar(40) = NULL,
  @c4 varchar(25) = NULL,
  @c5 varchar(10) = NULL,
  @c6 varchar(40) = NULL,
  @c7 varchar(40) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(25) = NULL,
  @c10 varchar(255) = NULL,
  @c11 varchar(12) = NULL,
  @c12 varchar(40) = NULL,
  @c13 varchar(40) = NULL,
  @c14 varchar(16) = NULL,
  @c15 varchar(255) = NULL,
  @c16 varchar(10) = NULL,
  @c17 varchar(10) = NULL,
  @c18 varchar(10) = NULL,
  @c19 varchar(12) = NULL,
  @c20 numeric(21,6) = NULL,
  @c21 char(1) = NULL,
  @c22 char(1) = NULL,
  @c23 varchar(30) = NULL,
  @c24 varchar(30) = NULL,
  @c25 varchar(30) = NULL,
  @c26 numeric(18,0) = NULL,
  @c27 datetime2(0) = NULL,
  @pkc1 varchar(12) = NULL,
  @pkc2 numeric(4,0) = NULL,
  @pkc3 numeric(18,0) = NULL,
  @bitmap binary(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,4,1) & 2 = 2)  begin 
update [FGEN_SG].[PARTY_ACCNT_HIST] set
  [PARTYID] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [PARTYID] end,
  [SCN] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [SCN] end,
  [AC_NUMBER] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [AC_NUMBER] end,
  [AGRMT_NUMBER] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [AGRMT_NUMBER] end,
  [CHQ_TYPE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CHQ_TYPE] end,
  [DRW_BANK] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [DRW_BANK] end,
  [DRW_BRANCH] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRW_BRANCH] end,
  [HOLD_FLAG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [HOLD_FLAG] end,
  [MAX_CREDIT_PERIOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [MAX_CREDIT_PERIOD] end,
  [NFO_ACTION] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NFO_ACTION] end,
  [PARTY_FOR_PAYMENT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [PARTY_FOR_PAYMENT] end,
  [STMT_ACC_FORMAT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [STMT_ACC_FORMAT] end,
  [STMT_ACC_FREQ] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [STMT_ACC_FREQ] end,
  [STMT_ACC_TYPE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [STMT_ACC_TYPE] end,
  [TERMS_N_CONDS] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [TERMS_N_CONDS] end,
  [METHOD_OF_PAYMENT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [METHOD_OF_PAYMENT] end,
  [METHOD_OF_PREMIUM_NOTICE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [METHOD_OF_PREMIUM_NOTICE] end,
  [SETTLEMENT_FREQUENCY] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SETTLEMENT_FREQUENCY] end,
  [BANK_CODE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [BANK_CODE] end,
  [MAX_CREDIT_LIMIT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MAX_CREDIT_LIMIT] end,
  [ACNT_TYPE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [ACNT_TYPE] end,
  [ACNT_STATUS] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ACNT_STATUS] end,
  [ACNT_HOLDER_FNAME] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [ACNT_HOLDER_FNAME] end,
  [ACNT_HOLDER_MNAME] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ACNT_HOLDER_MNAME] end,
  [ACNT_HOLDER_LNAME] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ACNT_HOLDER_LNAME] end,
  [ACNT_SEQ] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [ACNT_SEQ] end,
  [EXPTD_ACC_STL_DATE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [EXPTD_ACC_STL_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [ACNT_SEQ] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[ACNT_SEQ] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_ACCNT_HIST]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[PARTY_ACCNT_HIST] set
  [AC_NUMBER] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [AC_NUMBER] end,
  [AGRMT_NUMBER] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [AGRMT_NUMBER] end,
  [CHQ_TYPE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CHQ_TYPE] end,
  [DRW_BANK] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [DRW_BANK] end,
  [DRW_BRANCH] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [DRW_BRANCH] end,
  [HOLD_FLAG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [HOLD_FLAG] end,
  [MAX_CREDIT_PERIOD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [MAX_CREDIT_PERIOD] end,
  [NFO_ACTION] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [NFO_ACTION] end,
  [PARTY_FOR_PAYMENT] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [PARTY_FOR_PAYMENT] end,
  [STMT_ACC_FORMAT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [STMT_ACC_FORMAT] end,
  [STMT_ACC_FREQ] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [STMT_ACC_FREQ] end,
  [STMT_ACC_TYPE] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [STMT_ACC_TYPE] end,
  [TERMS_N_CONDS] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [TERMS_N_CONDS] end,
  [METHOD_OF_PAYMENT] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [METHOD_OF_PAYMENT] end,
  [METHOD_OF_PREMIUM_NOTICE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [METHOD_OF_PREMIUM_NOTICE] end,
  [SETTLEMENT_FREQUENCY] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [SETTLEMENT_FREQUENCY] end,
  [BANK_CODE] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [BANK_CODE] end,
  [MAX_CREDIT_LIMIT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [MAX_CREDIT_LIMIT] end,
  [ACNT_TYPE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [ACNT_TYPE] end,
  [ACNT_STATUS] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [ACNT_STATUS] end,
  [ACNT_HOLDER_FNAME] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [ACNT_HOLDER_FNAME] end,
  [ACNT_HOLDER_MNAME] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [ACNT_HOLDER_MNAME] end,
  [ACNT_HOLDER_LNAME] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [ACNT_HOLDER_LNAME] end,
  [EXPTD_ACC_STL_DATE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [EXPTD_ACC_STL_DATE] end   where [PARTYID] = @pkc1
  and [SCN] = @pkc2
  and [ACNT_SEQ] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[PARTYID] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[SCN] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[ACNT_SEQ] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[PARTY_ACCNT_HIST]', @param2=@primarykey_text   End
end 
end 
