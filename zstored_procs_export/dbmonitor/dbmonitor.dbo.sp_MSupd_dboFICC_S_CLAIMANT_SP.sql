-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboFICC_S_CLAIMANT_SP

create procedure [sp_MSupd_dboFICC_S_CLAIMANT_SP]
  @c1 varchar(16) = NULL,
  @c2 varchar(12) = NULL,
  @c3 numeric(3,0) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(4) = NULL,
  @c6 varchar(20) = NULL,
  @c7 numeric(5,2) = NULL,
  @c8 numeric(21,6) = NULL,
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
  @c20 varchar(30) = NULL,
  @c21 varchar(80) = NULL,
  @c22 varchar(80) = NULL,
  @c23 varchar(30) = NULL,
  @c24 varchar(30) = NULL,
  @c25 varchar(30) = NULL,
  @c26 varchar(30) = NULL,
  @c27 varchar(1) = NULL,
  @c28 numeric(21,6) = NULL,
  @c29 numeric(21,6) = NULL,
  @c30 numeric(21,6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 varchar(90) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(12) = NULL,
  @pkc3 numeric(3,0) = NULL,
  @bitmap binary(5)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4)  begin 
update [FGEN_SG].[FICC_S_CLAIMANT_SP] set
  [CLAIMNO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [CLAIMNO] end,
  [CLIENTCD] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [CLIENTCD] end,
  [CLIENTSEQ] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [CLIENTSEQ] end,
  [CLIENTROLE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CLIENTROLE] end,
  [CLIENTSUB_ROLE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CLIENTSUB_ROLE] end,
  [CLIENTREF_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CLIENTREF_NO] end,
  [CLIENTSHARE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLIENTSHARE] end,
  [CLIENTBAL_ORG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CLIENTBAL_ORG] end,
  [CLIENT_PAID_ORG] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CLIENT_PAID_ORG] end,
  [CLIENT_BAL_BASE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CLIENT_BAL_BASE] end,
  [CLIENT_PAID_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CLIENT_PAID_BASE] end,
  [CLIENT_BAL_PRM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CLIENT_BAL_PRM] end,
  [CLIENT_PAID_PRM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CLIENT_PAID_PRM] end,
  [OUR_CLI_BAL_ORG] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OUR_CLI_BAL_ORG] end,
  [OUR_CLI_PAID_ORG] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OUR_CLI_PAID_ORG] end,
  [OUR_CLI_BAL_BASE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OUR_CLI_BAL_BASE] end,
  [OUR_CLI_PAID_BASE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OUR_CLI_PAID_BASE] end,
  [OUR_CLI_BAL_PRM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OUR_CLI_BAL_PRM] end,
  [OUR_CLI_PAID_PRM] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OUR_CLI_PAID_PRM] end,
  [CLIENT_CONTACT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [CLIENT_CONTACT] end,
  [CLIENT_PHONE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [CLIENT_PHONE] end,
  [CLIENT_FAX] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CLIENT_FAX] end,
  [CLIENT_REMARKS1] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [CLIENT_REMARKS1] end,
  [CLIENT_REMARKS2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CLIENT_REMARKS2] end,
  [CLIENT_TEXT1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [CLIENT_TEXT1] end,
  [CLIENT_TEXT2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [CLIENT_TEXT2] end,
  [CL_SP] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [CL_SP] end,
  [CLIENT_SAV_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [CLIENT_SAV_BASE] end,
  [CLIENT_SAV_PRM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [CLIENT_SAV_PRM] end,
  [CLIENT_SAV_ORG] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLIENT_SAV_ORG] end,
  [OUR_CLI_SAV_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [OUR_CLI_SAV_BASE] end,
  [OUR_CLI_SAV_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [OUR_CLI_SAV_PRM] end,
  [OUR_CLI_SAV_ORG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [OUR_CLI_SAV_ORG] end,
  [CLIENT_AMT] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [CLIENT_AMT] end,
  [CLIENT_DESC] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [CLIENT_DESC] end   where [CLAIMNO] = @pkc1
  and [CLIENTCD] = @pkc2
  and [CLIENTSEQ] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTCD] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTSEQ] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMANT_SP]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[FICC_S_CLAIMANT_SP] set
  [CLIENTROLE] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [CLIENTROLE] end,
  [CLIENTSUB_ROLE] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [CLIENTSUB_ROLE] end,
  [CLIENTREF_NO] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [CLIENTREF_NO] end,
  [CLIENTSHARE] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [CLIENTSHARE] end,
  [CLIENTBAL_ORG] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [CLIENTBAL_ORG] end,
  [CLIENT_PAID_ORG] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [CLIENT_PAID_ORG] end,
  [CLIENT_BAL_BASE] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [CLIENT_BAL_BASE] end,
  [CLIENT_PAID_BASE] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [CLIENT_PAID_BASE] end,
  [CLIENT_BAL_PRM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [CLIENT_BAL_PRM] end,
  [CLIENT_PAID_PRM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [CLIENT_PAID_PRM] end,
  [OUR_CLI_BAL_ORG] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [OUR_CLI_BAL_ORG] end,
  [OUR_CLI_PAID_ORG] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [OUR_CLI_PAID_ORG] end,
  [OUR_CLI_BAL_BASE] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [OUR_CLI_BAL_BASE] end,
  [OUR_CLI_PAID_BASE] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [OUR_CLI_PAID_BASE] end,
  [OUR_CLI_BAL_PRM] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [OUR_CLI_BAL_PRM] end,
  [OUR_CLI_PAID_PRM] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [OUR_CLI_PAID_PRM] end,
  [CLIENT_CONTACT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [CLIENT_CONTACT] end,
  [CLIENT_PHONE] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [CLIENT_PHONE] end,
  [CLIENT_FAX] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [CLIENT_FAX] end,
  [CLIENT_REMARKS1] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [CLIENT_REMARKS1] end,
  [CLIENT_REMARKS2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [CLIENT_REMARKS2] end,
  [CLIENT_TEXT1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [CLIENT_TEXT1] end,
  [CLIENT_TEXT2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [CLIENT_TEXT2] end,
  [CL_SP] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [CL_SP] end,
  [CLIENT_SAV_BASE] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [CLIENT_SAV_BASE] end,
  [CLIENT_SAV_PRM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [CLIENT_SAV_PRM] end,
  [CLIENT_SAV_ORG] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [CLIENT_SAV_ORG] end,
  [OUR_CLI_SAV_BASE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [OUR_CLI_SAV_BASE] end,
  [OUR_CLI_SAV_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [OUR_CLI_SAV_PRM] end,
  [OUR_CLI_SAV_ORG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [OUR_CLI_SAV_ORG] end,
  [CLIENT_AMT] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [CLIENT_AMT] end,
  [CLIENT_DESC] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [CLIENT_DESC] end   where [CLAIMNO] = @pkc1
  and [CLIENTCD] = @pkc2
  and [CLIENTSEQ] = @pkc3
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[CLAIMNO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTCD] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[CLIENTSEQ] = ' + convert(nvarchar(100),@pkc3,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[FICC_S_CLAIMANT_SP]', @param2=@primarykey_text   End
end 
end 
