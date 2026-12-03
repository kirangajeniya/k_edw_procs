-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL1H

create procedure [sp_MSupd_dboIUMPL1H]
  @c1 varchar(16) = NULL,
  @c2 varchar(5) = NULL,
  @c3 varchar(3) = NULL,
  @c4 numeric(2,0) = NULL,
  @c5 varchar(2) = NULL,
  @c6 varchar(2) = NULL,
  @c7 varchar(1) = NULL,
  @c8 varchar(2) = NULL,
  @c9 varchar(2) = NULL,
  @c10 varchar(4) = NULL,
  @c11 varchar(4) = NULL,
  @c12 varchar(12) = NULL,
  @c13 varchar(12) = NULL,
  @c14 varchar(12) = NULL,
  @c15 varchar(12) = NULL,
  @c16 varchar(12) = NULL,
  @c17 varchar(12) = NULL,
  @c18 varchar(4) = NULL,
  @c19 numeric(6,0) = NULL,
  @c20 numeric(6,0) = NULL,
  @c21 varchar(1) = NULL,
  @c22 varchar(1) = NULL,
  @c23 varchar(2) = NULL,
  @c24 varchar(2) = NULL,
  @c25 varchar(4) = NULL,
  @c26 varchar(4) = NULL,
  @c27 varchar(1) = NULL,
  @c28 varchar(20) = NULL,
  @c29 numeric(1,0) = NULL,
  @c30 numeric(1,0) = NULL,
  @c31 varchar(1) = NULL,
  @c32 varchar(1) = NULL,
  @c33 varchar(1) = NULL,
  @c34 varchar(4) = NULL,
  @c35 varchar(10) = NULL,
  @c36 varchar(10) = NULL,
  @c37 varchar(6) = NULL,
  @c38 varchar(1) = NULL,
  @c39 numeric(10,0) = NULL,
  @c40 numeric(6,0) = NULL,
  @c41 varchar(30) = NULL,
  @pkc1 varchar(16) = NULL,
  @bitmap binary(6)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IUMPL1H] set
  [IUWP1_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP1_POL_NO] end,
  [IUWP1_LAST_ITEM_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP1_LAST_ITEM_NO] end,
  [IUWP1_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP1_LAST_POL_ENDT_NO] end,
  [IUWP1_MAX_SECT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_MAX_SECT_NO] end,
  [IUWP1_POL_ST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_POL_ST] end,
  [IUWP1_RENEWAL_ST] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_RENEWAL_ST] end,
  [IUWP1_CATG_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP1_CATG_CD] end,
  [IUWP1_BR_CD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP1_BR_CD] end,
  [IUWP1_INCP_BR_CD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP1_INCP_BR_CD] end,
  [IUWP1_PRD_CD] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP1_PRD_CD] end,
  [IUWP1_INCP_PRD_CD] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP1_INCP_PRD_CD] end,
  [IUWP1_ACC_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP1_ACC_CD] end,
  [IUWP1_INCP_ACC_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP1_INCP_ACC_CD] end,
  [IUWP1_CLI_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP1_CLI_CD] end,
  [IUWP1_INCP_CLI_CD] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP1_INCP_CLI_CD] end,
  [IUWP1_ORACC_CD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP1_ORACC_CD] end,
  [IUWP1_INCP_ORACC_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP1_INCP_ORACC_CD] end,
  [IUWP1_UWYR] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP1_UWYR] end,
  [IUWP1_ICP_DT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_ICP_DT] end,
  [IUWP1_EXP_DT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_EXP_DT] end,
  [IUWP1_RI_MTHD] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_RI_MTHD] end,
  [IUWP1_RI_LVL] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_RI_LVL] end,
  [IUWP1_RENEW_MTHD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP1_RENEW_MTHD] end,
  [IUWP1_RN_CD] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP1_RN_CD] end,
  [IUWP1_SI_CUR] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP1_SI_CUR] end,
  [IUWP1_PRM_CUR] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP1_PRM_CUR] end,
  [IUWP1_POL_CREF_TYPE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP1_POL_CREF_TYPE] end,
  [IUWP1_POL_CREF_NO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP1_POL_CREF_NO] end,
  [IUWP1_POL_NO_CLAIM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP1_POL_NO_CLAIM] end,
  [IUWP1_POL_NO_ENDT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP1_POL_NO_ENDT] end,
  [IUWP1_COINS_PREM100X] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP1_COINS_PREM100X] end,
  [IUWP1_COINS_CLAIM100X] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP1_COINS_CLAIM100X] end,
  [IUWP1_ALT_NO_FLG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP1_ALT_NO_FLG] end,
  [IUWP1_REASON] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP1_REASON] end,
  [ZS_TDAV1] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [ZS_TDAV2] end,
  [IUWP1_COLL_STOP] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP1_COLL_STOP] end,
  [IUWP1_MANDT_SERV] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP1_MANDT_SERV] end,
  [IUWP1_MANDT_SYN] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP1_MANDT_SYN] end,
  [IUWP1_TOT_CLM] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP1_TOT_CLM] end,
  [IUWP1_LAST_OPR_ID] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP1_LAST_OPR_ID] end   where [IUWP1_POL_NO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL1H]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL1H] set
  [IUWP1_LAST_ITEM_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP1_LAST_ITEM_NO] end,
  [IUWP1_LAST_POL_ENDT_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP1_LAST_POL_ENDT_NO] end,
  [IUWP1_MAX_SECT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP1_MAX_SECT_NO] end,
  [IUWP1_POL_ST] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP1_POL_ST] end,
  [IUWP1_RENEWAL_ST] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP1_RENEWAL_ST] end,
  [IUWP1_CATG_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP1_CATG_CD] end,
  [IUWP1_BR_CD] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP1_BR_CD] end,
  [IUWP1_INCP_BR_CD] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP1_INCP_BR_CD] end,
  [IUWP1_PRD_CD] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP1_PRD_CD] end,
  [IUWP1_INCP_PRD_CD] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP1_INCP_PRD_CD] end,
  [IUWP1_ACC_CD] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP1_ACC_CD] end,
  [IUWP1_INCP_ACC_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP1_INCP_ACC_CD] end,
  [IUWP1_CLI_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP1_CLI_CD] end,
  [IUWP1_INCP_CLI_CD] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP1_INCP_CLI_CD] end,
  [IUWP1_ORACC_CD] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP1_ORACC_CD] end,
  [IUWP1_INCP_ORACC_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP1_INCP_ORACC_CD] end,
  [IUWP1_UWYR] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP1_UWYR] end,
  [IUWP1_ICP_DT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP1_ICP_DT] end,
  [IUWP1_EXP_DT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP1_EXP_DT] end,
  [IUWP1_RI_MTHD] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP1_RI_MTHD] end,
  [IUWP1_RI_LVL] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP1_RI_LVL] end,
  [IUWP1_RENEW_MTHD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP1_RENEW_MTHD] end,
  [IUWP1_RN_CD] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP1_RN_CD] end,
  [IUWP1_SI_CUR] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP1_SI_CUR] end,
  [IUWP1_PRM_CUR] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP1_PRM_CUR] end,
  [IUWP1_POL_CREF_TYPE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP1_POL_CREF_TYPE] end,
  [IUWP1_POL_CREF_NO] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP1_POL_CREF_NO] end,
  [IUWP1_POL_NO_CLAIM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP1_POL_NO_CLAIM] end,
  [IUWP1_POL_NO_ENDT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP1_POL_NO_ENDT] end,
  [IUWP1_COINS_PREM100X] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP1_COINS_PREM100X] end,
  [IUWP1_COINS_CLAIM100X] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP1_COINS_CLAIM100X] end,
  [IUWP1_ALT_NO_FLG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP1_ALT_NO_FLG] end,
  [IUWP1_REASON] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP1_REASON] end,
  [ZS_TDAV1] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [ZS_TDAV1] end,
  [ZS_TDAV2] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [ZS_TDAV2] end,
  [IUWP1_COLL_STOP] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP1_COLL_STOP] end,
  [IUWP1_MANDT_SERV] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP1_MANDT_SERV] end,
  [IUWP1_MANDT_SYN] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP1_MANDT_SYN] end,
  [IUWP1_TOT_CLM] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP1_TOT_CLM] end,
  [IUWP1_LAST_OPR_ID] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP1_LAST_OPR_ID] end   where [IUWP1_POL_NO] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP1_POL_NO] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL1H]', @param2=@primarykey_text   End
end 
end 
