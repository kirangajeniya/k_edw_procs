-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_M_CLAIMCODE

create procedure [sp_MSupd_dboFICC_M_CLAIMCODE]
  @c1 varchar(16) = NULL,
  @c2 varchar(6) = NULL,
  @c3 numeric(21,6) = NULL,
  @c4 numeric(21,6) = NULL,
  @c5 numeric(21,6) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 numeric(21,6) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 numeric(21,6) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 numeric(21,6) = NULL,
  @c13 numeric(21,6) = NULL,
  @c14 numeric(21,6) = NULL,
  @c15 varchar(6) = NULL,
  @c16 varchar(4) = NULL,
  @c17 varchar(4) = NULL,
  @c18 varchar(1) = NULL,
  @c19 varchar(4) = NULL,
  @c20 numeric(21,6) = NULL,
  @c21 numeric(14,6) = NULL,
  @c22 numeric(5,0) = NULL,
  @c23 numeric(21,6) = NULL,
  @c24 numeric(21,6) = NULL,
  @c25 numeric(21,6) = NULL,
  @c26 numeric(21,6) = NULL,
  @c27 varchar(1) = NULL,
  @c28 numeric(21,6) = NULL,
  @c29 numeric(21,6) = NULL,
  @c30 numeric(21,6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 numeric(21,6) = NULL,
  @c36 varchar(1) = NULL,
  @c37 numeric(21,6) = NULL,
  @c38 numeric(21,6) = NULL,
  @c39 varchar(1) = NULL,
  @c40 varchar(255) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(6) = NULL,
  @pkc3 varchar(6) = NULL,
  @pkc4 varchar(4) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,2,1) & 64 = 64) or   (substring(@bitmap,3,1) & 4 = 4)  begin 
update [FGEN_SG].[FICC_M_CLAIMCODE] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [CLAIM_CD] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CLAIM_CD] end,
  [CLAIM_OPEN_BAL_ORG] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CLAIM_OPEN_BAL_ORG] end,
  [CLAIM_TRANS_AMT_ORG] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CLAIM_TRANS_AMT_ORG] end,
  [CLAIM_OPEN_BAL_BASE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CLAIM_OPEN_BAL_BASE] end,
  [CLAIM_TRANS_AMT_BASE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CLAIM_TRANS_AMT_BASE] end,
  [CLAIM_OPEN_BAL_PRM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLAIM_OPEN_BAL_PRM] end,
  [CLAIM_TRANS_AMT_PRM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CLAIM_TRANS_AMT_PRM] end,
  [CLAIM_OUR_OPEN_BAL_ORG] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CLAIM_OUR_OPEN_BAL_ORG] end,
  [CLAIM_OUR_TRANS_AMT_ORG] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CLAIM_OUR_TRANS_AMT_ORG] end,
  [CLAIM_OUR_OPEN_BAL_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CLAIM_OUR_OPEN_BAL_BASE] end,
  [CLAIM_OUR_TRANS_AMT_BASE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CLAIM_OUR_TRANS_AMT_BASE] end,
  [CLAIM_OUR_OPEN_BAL_PRM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CLAIM_OUR_OPEN_BAL_PRM] end,
  [CLAIM_OUR_TRANS_AMT_PRM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CLAIM_OUR_TRANS_AMT_PRM] end,
  [PRM_CD] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [PRM_CD] end,
  [CLAIM_CUR] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [CLAIM_CUR] end,
  [CATAST_ZONE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CATAST_ZONE] end,
  [CLAIM_CD_TYPE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [CLAIM_CD_TYPE] end,
  [MVMTNO] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [MVMTNO] end,
  [CLAIM_CLOSE_AMT_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [CLAIM_CLOSE_AMT_ORG] end,
  [RATE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [RATE] end,
  [CLAIM_SEQ] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CLAIM_SEQ] end,
  [CLAIM_OPEN_BAL_CCC] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [CLAIM_OPEN_BAL_CCC] end,
  [CLAIM_TRANS_AMT_CCC] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CLAIM_TRANS_AMT_CCC] end,
  [CLAIM_OUR_OPEN_BAL_CCC] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [CLAIM_OUR_OPEN_BAL_CCC] end,
  [CLAIM_OUR_TRANS_AMT_CCC] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [CLAIM_OUR_TRANS_AMT_CCC] end,
  [RECALCULATEFLAG] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [RECALCULATEFLAG] end,
  [CLAIM_CLOSE_AMT_PAY] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [CLAIM_CLOSE_AMT_PAY] end,
  [CLAIM_CLOSE_AMT_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [CLAIM_CLOSE_AMT_BASE] end,
  [CLAIM_CLOSE_AMT_CCC] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLAIM_CLOSE_AMT_CCC] end,
  [CLAIM_CLOSE_AMT_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [CLAIM_CLOSE_AMT_PRM] end,
  [CLAIM_TRANS_AMT_PAY] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [CLAIM_TRANS_AMT_PAY] end,
  [CLAIM_OUR_TRANS_AMT_PAY] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [CLAIM_OUR_TRANS_AMT_PAY] end,
  [CLAIM_OUR_OPEN_BAL_PAY] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [CLAIM_OUR_OPEN_BAL_PAY] end,
  [CLAIM_OPEN_BAL_PAY] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [CLAIM_OPEN_BAL_PAY] end,
  [PREVIOUSMVMT] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [PREVIOUSMVMT] end,
  [RESERVEAMT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [RESERVEAMT] end,
  [DEDUCTIBLEAMT] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [DEDUCTIBLEAMT] end,
  [OWNDAMAGEFLAG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [OWNDAMAGEFLAG] end,
  [REMARKS] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [REMARKS] end   where [CLAIMNO] = @pkc1
  and [CLAIM_CD] = @pkc2
  and [PRM_CD] = @pkc3
  and [MVMTNO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CLAIM_CD] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PRM_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CLAIMCODE]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_M_CLAIMCODE] set
  [CLAIM_OPEN_BAL_ORG] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CLAIM_OPEN_BAL_ORG] end,
  [CLAIM_TRANS_AMT_ORG] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CLAIM_TRANS_AMT_ORG] end,
  [CLAIM_OPEN_BAL_BASE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CLAIM_OPEN_BAL_BASE] end,
  [CLAIM_TRANS_AMT_BASE] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CLAIM_TRANS_AMT_BASE] end,
  [CLAIM_OPEN_BAL_PRM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLAIM_OPEN_BAL_PRM] end,
  [CLAIM_TRANS_AMT_PRM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CLAIM_TRANS_AMT_PRM] end,
  [CLAIM_OUR_OPEN_BAL_ORG] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CLAIM_OUR_OPEN_BAL_ORG] end,
  [CLAIM_OUR_TRANS_AMT_ORG] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CLAIM_OUR_TRANS_AMT_ORG] end,
  [CLAIM_OUR_OPEN_BAL_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CLAIM_OUR_OPEN_BAL_BASE] end,
  [CLAIM_OUR_TRANS_AMT_BASE] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CLAIM_OUR_TRANS_AMT_BASE] end,
  [CLAIM_OUR_OPEN_BAL_PRM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CLAIM_OUR_OPEN_BAL_PRM] end,
  [CLAIM_OUR_TRANS_AMT_PRM] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [CLAIM_OUR_TRANS_AMT_PRM] end,
  [CLAIM_CUR] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [CLAIM_CUR] end,
  [CATAST_ZONE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [CATAST_ZONE] end,
  [CLAIM_CD_TYPE] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [CLAIM_CD_TYPE] end,
  [CLAIM_CLOSE_AMT_ORG] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [CLAIM_CLOSE_AMT_ORG] end,
  [RATE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [RATE] end,
  [CLAIM_SEQ] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CLAIM_SEQ] end,
  [CLAIM_OPEN_BAL_CCC] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [CLAIM_OPEN_BAL_CCC] end,
  [CLAIM_TRANS_AMT_CCC] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CLAIM_TRANS_AMT_CCC] end,
  [CLAIM_OUR_OPEN_BAL_CCC] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [CLAIM_OUR_OPEN_BAL_CCC] end,
  [CLAIM_OUR_TRANS_AMT_CCC] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [CLAIM_OUR_TRANS_AMT_CCC] end,
  [RECALCULATEFLAG] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [RECALCULATEFLAG] end,
  [CLAIM_CLOSE_AMT_PAY] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [CLAIM_CLOSE_AMT_PAY] end,
  [CLAIM_CLOSE_AMT_BASE] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [CLAIM_CLOSE_AMT_BASE] end,
  [CLAIM_CLOSE_AMT_CCC] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLAIM_CLOSE_AMT_CCC] end,
  [CLAIM_CLOSE_AMT_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [CLAIM_CLOSE_AMT_PRM] end,
  [CLAIM_TRANS_AMT_PAY] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [CLAIM_TRANS_AMT_PAY] end,
  [CLAIM_OUR_TRANS_AMT_PAY] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [CLAIM_OUR_TRANS_AMT_PAY] end,
  [CLAIM_OUR_OPEN_BAL_PAY] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [CLAIM_OUR_OPEN_BAL_PAY] end,
  [CLAIM_OPEN_BAL_PAY] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [CLAIM_OPEN_BAL_PAY] end,
  [PREVIOUSMVMT] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [PREVIOUSMVMT] end,
  [RESERVEAMT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [RESERVEAMT] end,
  [DEDUCTIBLEAMT] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [DEDUCTIBLEAMT] end,
  [OWNDAMAGEFLAG] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [OWNDAMAGEFLAG] end,
  [REMARKS] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [REMARKS] end   where [CLAIMNO] = @pkc1
  and [CLAIM_CD] = @pkc2
  and [PRM_CD] = @pkc3
  and [MVMTNO] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CLAIM_CD] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[PRM_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[MVMTNO] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_M_CLAIMCODE]', @param2=@primarykey_text   End
end 
end 
