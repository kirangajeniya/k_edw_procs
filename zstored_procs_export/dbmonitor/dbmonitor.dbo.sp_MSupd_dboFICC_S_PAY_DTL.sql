-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_S_PAY_DTL

create procedure [sp_MSupd_dboFICC_S_PAY_DTL]
  @c1 varchar(16) = NULL,
  @c2 varchar(20) = NULL,
  @c3 varchar(12) = NULL,
  @c4 varchar(8) = NULL,
  @c5 varchar(4) = NULL,
  @c6 numeric(5,0) = NULL,
  @c7 varchar(1) = NULL,
  @c8 varchar(1) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 numeric(21,6) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 numeric(21,6) = NULL,
  @c13 numeric(21,6) = NULL,
  @c14 numeric(21,6) = NULL,
  @c15 numeric(21,6) = NULL,
  @c16 numeric(21,6) = NULL,
  @c17 numeric(21,6) = NULL,
  @c18 numeric(21,6) = NULL,
  @c19 numeric(21,6) = NULL,
  @c20 numeric(21,6) = NULL,
  @c21 numeric(21,6) = NULL,
  @c22 numeric(21,6) = NULL,
  @c23 numeric(21,6) = NULL,
  @c24 numeric(21,6) = NULL,
  @c25 varchar(1) = NULL,
  @c26 varchar(255) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(20) = NULL,
  @pkc3 varchar(12) = NULL,
  @pkc4 varchar(8) = NULL,
  @bitmap binary(4)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8)  begin 
update [FGEN_SG].[FICC_S_PAY_DTL] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [PAYEE_TYPE] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [PAYEE_TYPE] end,
  [PAYEE_CODE] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [PAYEE_CODE] end,
  [CLAIM_CODE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CLAIM_CODE] end,
  [CURRENCYCD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CURRENCYCD] end,
  [SEQ_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [SEQ_NO] end,
  [CLAIM_CODE_TP] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLAIM_CODE_TP] end,
  [UNALLOC_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [UNALLOC_AMT] end,
  [TRANS_AMT_BASE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [TRANS_AMT_BASE] end,
  [TRANS_AMT_CLAIM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [TRANS_AMT_CLAIM] end,
  [TRANS_AMT_PAY] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TRANS_AMT_PAY] end,
  [TRANS_AMT_PREMIUM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [TRANS_AMT_PREMIUM] end,
  [OP_BAL_BASE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [OP_BAL_BASE] end,
  [OP_BAL_CLAIM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OP_BAL_CLAIM] end,
  [OP_BAL_PAY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OP_BAL_PAY] end,
  [OP_BAL_PREMIUM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OP_BAL_PREMIUM] end,
  [OUR_OP_BAL_BASE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OUR_OP_BAL_BASE] end,
  [OUR_OP_BAL_CLAIM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OUR_OP_BAL_CLAIM] end,
  [OUR_OP_BAL_PAY] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OUR_OP_BAL_PAY] end,
  [OUR_OP_BAL_PREMIUM] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [OUR_OP_BAL_PREMIUM] end,
  [OUR_TRANS_AMT_BASE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [OUR_TRANS_AMT_BASE] end,
  [OUR_TRANS_AMT_CLAIM] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [OUR_TRANS_AMT_CLAIM] end,
  [OUR_TRANS_AMT_PAY] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [OUR_TRANS_AMT_PAY] end,
  [OUR_TRANS_AMT_PREMIUM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [OUR_TRANS_AMT_PREMIUM] end,
  [RECALCULATE] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [RECALCULATE] end,
  [REMARKS] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [REMARKS] end   where [CLAIMNO] = @pkc1
  and [PAYEE_TYPE] = @pkc2
  and [PAYEE_CODE] = @pkc3
  and [CLAIM_CODE] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_TYPE] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_CODE] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[CLAIM_CODE] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_PAY_DTL]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_S_PAY_DTL] set
  [CURRENCYCD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CURRENCYCD] end,
  [SEQ_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [SEQ_NO] end,
  [CLAIM_CODE_TP] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLAIM_CODE_TP] end,
  [UNALLOC_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [UNALLOC_AMT] end,
  [TRANS_AMT_BASE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [TRANS_AMT_BASE] end,
  [TRANS_AMT_CLAIM] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [TRANS_AMT_CLAIM] end,
  [TRANS_AMT_PAY] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [TRANS_AMT_PAY] end,
  [TRANS_AMT_PREMIUM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [TRANS_AMT_PREMIUM] end,
  [OP_BAL_BASE] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [OP_BAL_BASE] end,
  [OP_BAL_CLAIM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OP_BAL_CLAIM] end,
  [OP_BAL_PAY] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OP_BAL_PAY] end,
  [OP_BAL_PREMIUM] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OP_BAL_PREMIUM] end,
  [OUR_OP_BAL_BASE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OUR_OP_BAL_BASE] end,
  [OUR_OP_BAL_CLAIM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OUR_OP_BAL_CLAIM] end,
  [OUR_OP_BAL_PAY] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OUR_OP_BAL_PAY] end,
  [OUR_OP_BAL_PREMIUM] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [OUR_OP_BAL_PREMIUM] end,
  [OUR_TRANS_AMT_BASE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [OUR_TRANS_AMT_BASE] end,
  [OUR_TRANS_AMT_CLAIM] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [OUR_TRANS_AMT_CLAIM] end,
  [OUR_TRANS_AMT_PAY] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [OUR_TRANS_AMT_PAY] end,
  [OUR_TRANS_AMT_PREMIUM] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [OUR_TRANS_AMT_PREMIUM] end,
  [RECALCULATE] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [RECALCULATE] end,
  [REMARKS] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [REMARKS] end   where [CLAIMNO] = @pkc1
  and [PAYEE_TYPE] = @pkc2
  and [PAYEE_CODE] = @pkc3
  and [CLAIM_CODE] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_TYPE] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PAYEE_CODE] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[CLAIM_CODE] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_PAY_DTL]', @param2=@primarykey_text   End
end 
end 
