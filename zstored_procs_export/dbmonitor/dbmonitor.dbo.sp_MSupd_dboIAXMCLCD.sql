-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMCLCD

create procedure [sp_MSupd_dboIAXMCLCD]
  @c1 varchar(4) = NULL,
  @c2 varchar(60) = NULL,
  @c3 varchar(1) = NULL,
  @c4 varchar(4) = NULL,
  @c5 varchar(4) = NULL,
  @c6 varchar(4) = NULL,
  @c7 varchar(4) = NULL,
  @c8 varchar(4) = NULL,
  @c9 varchar(4) = NULL,
  @c10 varchar(1) = NULL,
  @c11 varchar(4) = NULL,
  @c12 varchar(4) = NULL,
  @c13 varchar(8) = NULL,
  @c14 varchar(4) = NULL,
  @c15 varchar(4) = NULL,
  @c16 varchar(1) = NULL,
  @c17 varchar(1) = NULL,
  @c18 varchar(30) = NULL,
  @c19 varchar(8) = NULL,
  @c20 varchar(8) = NULL,
  @c21 numeric(6,0) = NULL,
  @c22 numeric(6,0) = NULL,
  @c23 varchar(1) = NULL,
  @c24 varchar(3) = NULL,
  @c25 varchar(8) = NULL,
  @c26 varchar(8) = NULL,
  @c27 numeric(6,0) = NULL,
  @c28 numeric(6,0) = NULL,
  @c29 varchar(1) = NULL,
  @c30 varchar(3) = NULL,
  @c31 varchar(8) = NULL,
  @c32 varchar(8) = NULL,
  @c33 numeric(6,0) = NULL,
  @c34 numeric(6,0) = NULL,
  @c35 varchar(1) = NULL,
  @c36 numeric(12,0) = NULL,
  @c37 numeric(6,0) = NULL,
  @c38 numeric(6,0) = NULL,
  @c39 varchar(10) = NULL,
  @c40 varchar(10) = NULL,
  @c41 varchar(10) = NULL,
  @c42 varchar(6) = NULL,
  @c43 numeric(12,8) = NULL,
  @c44 numeric(12,8) = NULL,
  @c45 numeric(12,8) = NULL,
  @c46 numeric(12,8) = NULL,
  @c47 numeric(12,8) = NULL,
  @c48 numeric(12,8) = NULL,
  @c49 numeric(12,8) = NULL,
  @c50 numeric(12,8) = NULL,
  @c51 numeric(12,8) = NULL,
  @c52 numeric(4,0) = NULL,
  @c53 numeric(4,0) = NULL,
  @c54 numeric(4,0) = NULL,
  @c55 numeric(4,0) = NULL,
  @c56 numeric(4,0) = NULL,
  @c57 numeric(4,0) = NULL,
  @c58 numeric(4,0) = NULL,
  @c59 numeric(4,0) = NULL,
  @c60 numeric(4,0) = NULL,
  @c61 varchar(1) = NULL,
  @c62 varchar(1) = NULL,
  @c63 varchar(4) = NULL,
  @c64 varchar(2) = NULL,
  @c65 varchar(1) = NULL,
  @c66 varchar(15) = NULL,
  @c67 varchar(10) = NULL,
  @c68 varchar(30) = NULL,
  @c69 varchar(30) = NULL,
  @c70 varchar(5) = NULL,
  @c71 varchar(1) = NULL,
  @c72 varchar(2000) = NULL,
  @c73 varchar(2000) = NULL,
  @pkc1 varchar(4) = NULL,
  @bitmap binary(10)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMCLCD] set
  [IAXCL_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXCL_CD] end,
  [IAXCL_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXCL_DC] end,
  [IAXCL_SCR_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXCL_SCR_CD] end,
  [IAXCL_RSK_CAT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXCL_RSK_CAT] end,
  [IAXCL_VEH_CL] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXCL_VEH_CL] end,
  [IAXCL_COV_TP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXCL_COV_TP] end,
  [IAXCL_USG_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXCL_USG_CD] end,
  [IAXCL_OCCUP_CAT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXCL_OCCUP_CAT] end,
  [IAXCL_MAR_STS] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXCL_MAR_STS] end,
  [IAXCL_SEX] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXCL_SEX] end,
  [IAXCL_SCL_BEN] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXCL_SCL_BEN] end,
  [IAXCL_BLD_TP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXCL_BLD_TP] end,
  [IAXCL_OCCUP_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXCL_OCCUP_CD] end,
  [IAXCL_INT_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXCL_INT_CD] end,
  [IAXCL_SHIP_CL] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXCL_SHIP_CL] end,
  [IAXCL_366_DAYS_FLAG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXCL_366_DAYS_FLAG] end,
  [IAXCL_COV_SCR_TP] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXCL_COV_SCR_TP] end,
  [IAXCL_ENT_ID] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXCL_ENT_ID] end,
  [IAXCL_ENT_TRM_ID] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXCL_ENT_TRM_ID] end,
  [IAXCL_ENT_FNC_ID] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXCL_ENT_FNC_ID] end,
  [IAXCL_ENT_DT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXCL_ENT_DT] end,
  [IAXCL_ENT_TM] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXCL_ENT_TM] end,
  [IAXCL_ENT_MOD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXCL_ENT_MOD] end,
  [IAXCL_AUT_ID1] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXCL_AUT_ID1] end,
  [IAXCL_AUT_TRM1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXCL_AUT_TRM1] end,
  [IAXCL_AUT_FNC1] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXCL_AUT_FNC1] end,
  [IAXCL_AUT_DT1] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXCL_AUT_DT1] end,
  [IAXCL_AUT_TM1] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXCL_AUT_TM1] end,
  [IAXCL_AUT_MOD1] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXCL_AUT_MOD1] end,
  [IAXCL_AUT_ID2] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXCL_AUT_ID2] end,
  [IAXCL_AUT_TRM2] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXCL_AUT_TRM2] end,
  [IAXCL_AUT_FNC2] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXCL_AUT_FNC2] end,
  [IAXCL_AUT_DT2] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXCL_AUT_DT2] end,
  [IAXCL_AUT_TM2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXCL_AUT_TM2] end,
  [IAXCL_AUT_MOD2] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXCL_AUT_MOD2] end,
  [IAXCL_TRANS_ID] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXCL_TRANS_ID] end,
  [IAXCL_EFF_DT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXCL_EFF_DT] end,
  [IAXCL_EFF_TM] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXCL_EFF_TM] end,
  [IAXCL_PROMPT1] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXCL_PROMPT1] end,
  [IAXCL_PROMPT2] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXCL_PROMPT2] end,
  [IAXCL_PROMPT3] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXCL_PROMPT3] end,
  [IAXCL_NCD_COV] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXCL_NCD_COV] end,
  [IAXCL_NCD_PER_TABL1] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXCL_NCD_PER_TABL1] end,
  [IAXCL_NCD_PER_TABL2] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXCL_NCD_PER_TABL2] end,
  [IAXCL_NCD_PER_TABL3] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXCL_NCD_PER_TABL3] end,
  [IAXCL_NCD_PER_TABL4] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXCL_NCD_PER_TABL4] end,
  [IAXCL_NCD_PER_TABL5] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXCL_NCD_PER_TABL5] end,
  [IAXCL_NCD_PER_TABL6] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXCL_NCD_PER_TABL6] end,
  [IAXCL_NCD_PER_TABL7] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IAXCL_NCD_PER_TABL7] end,
  [IAXCL_NCD_PER_TABL8] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXCL_NCD_PER_TABL8] end,
  [IAXCL_NCD_PER_TABL9] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXCL_NCD_PER_TABL9] end,
  [IAXCL_NCD_CLM_YR_TABL1] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXCL_NCD_CLM_YR_TABL1] end,
  [IAXCL_NCD_CLM_YR_TABL2] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXCL_NCD_CLM_YR_TABL2] end,
  [IAXCL_NCD_CLM_YR_TABL3] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXCL_NCD_CLM_YR_TABL3] end,
  [IAXCL_NCD_CLM_YR_TABL4] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXCL_NCD_CLM_YR_TABL4] end,
  [IAXCL_NCD_CLM_YR_TABL5] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXCL_NCD_CLM_YR_TABL5] end,
  [IAXCL_NCD_CLM_YR_TABL6] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXCL_NCD_CLM_YR_TABL6] end,
  [IAXCL_NCD_CLM_YR_TABL7] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXCL_NCD_CLM_YR_TABL7] end,
  [IAXCL_NCD_CLM_YR_TABL8] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXCL_NCD_CLM_YR_TABL8] end,
  [IAXCL_NCD_CLM_YR_TABL9] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IAXCL_NCD_CLM_YR_TABL9] end,
  [IAXCL_BLK_TYPE] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IAXCL_BLK_TYPE] end,
  [IAXCL_PIAM_TP] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IAXCL_PIAM_TP] end,
  [IAXCL_OTH_CLS] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IAXCL_OTH_CLS] end,
  [IAXCL_HK_MT] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXCL_HK_MT] end,
  [IAXCL_HK_MC] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXCL_HK_MC] end,
  [IAXCL_M_CLS_CD] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXCL_M_CLS_CD] end,
  [ZS_SDAV] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [ZS_SDAV] end,
  [IAXCL_RISK_TAB] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IAXCL_RISK_TAB] end,
  [IAXCL_COVG_TAB] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXCL_COVG_TAB] end,
  [HASALLOW] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [HASALLOW] end,
  [DEFUNCT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [DEFUNCT] end,
  [GRP_LIST] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [PROD_LIST] end   where [IAXCL_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXCL_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMCLCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMCLCD] set
  [IAXCL_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXCL_DC] end,
  [IAXCL_SCR_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXCL_SCR_CD] end,
  [IAXCL_RSK_CAT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXCL_RSK_CAT] end,
  [IAXCL_VEH_CL] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXCL_VEH_CL] end,
  [IAXCL_COV_TP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXCL_COV_TP] end,
  [IAXCL_USG_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXCL_USG_CD] end,
  [IAXCL_OCCUP_CAT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXCL_OCCUP_CAT] end,
  [IAXCL_MAR_STS] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXCL_MAR_STS] end,
  [IAXCL_SEX] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXCL_SEX] end,
  [IAXCL_SCL_BEN] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXCL_SCL_BEN] end,
  [IAXCL_BLD_TP] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXCL_BLD_TP] end,
  [IAXCL_OCCUP_CD] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXCL_OCCUP_CD] end,
  [IAXCL_INT_CD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXCL_INT_CD] end,
  [IAXCL_SHIP_CL] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXCL_SHIP_CL] end,
  [IAXCL_366_DAYS_FLAG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXCL_366_DAYS_FLAG] end,
  [IAXCL_COV_SCR_TP] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXCL_COV_SCR_TP] end,
  [IAXCL_ENT_ID] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXCL_ENT_ID] end,
  [IAXCL_ENT_TRM_ID] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXCL_ENT_TRM_ID] end,
  [IAXCL_ENT_FNC_ID] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXCL_ENT_FNC_ID] end,
  [IAXCL_ENT_DT] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXCL_ENT_DT] end,
  [IAXCL_ENT_TM] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXCL_ENT_TM] end,
  [IAXCL_ENT_MOD] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXCL_ENT_MOD] end,
  [IAXCL_AUT_ID1] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXCL_AUT_ID1] end,
  [IAXCL_AUT_TRM1] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXCL_AUT_TRM1] end,
  [IAXCL_AUT_FNC1] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXCL_AUT_FNC1] end,
  [IAXCL_AUT_DT1] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXCL_AUT_DT1] end,
  [IAXCL_AUT_TM1] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXCL_AUT_TM1] end,
  [IAXCL_AUT_MOD1] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXCL_AUT_MOD1] end,
  [IAXCL_AUT_ID2] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXCL_AUT_ID2] end,
  [IAXCL_AUT_TRM2] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXCL_AUT_TRM2] end,
  [IAXCL_AUT_FNC2] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXCL_AUT_FNC2] end,
  [IAXCL_AUT_DT2] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXCL_AUT_DT2] end,
  [IAXCL_AUT_TM2] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXCL_AUT_TM2] end,
  [IAXCL_AUT_MOD2] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXCL_AUT_MOD2] end,
  [IAXCL_TRANS_ID] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXCL_TRANS_ID] end,
  [IAXCL_EFF_DT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXCL_EFF_DT] end,
  [IAXCL_EFF_TM] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXCL_EFF_TM] end,
  [IAXCL_PROMPT1] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXCL_PROMPT1] end,
  [IAXCL_PROMPT2] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXCL_PROMPT2] end,
  [IAXCL_PROMPT3] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXCL_PROMPT3] end,
  [IAXCL_NCD_COV] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXCL_NCD_COV] end,
  [IAXCL_NCD_PER_TABL1] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXCL_NCD_PER_TABL1] end,
  [IAXCL_NCD_PER_TABL2] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXCL_NCD_PER_TABL2] end,
  [IAXCL_NCD_PER_TABL3] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXCL_NCD_PER_TABL3] end,
  [IAXCL_NCD_PER_TABL4] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXCL_NCD_PER_TABL4] end,
  [IAXCL_NCD_PER_TABL5] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXCL_NCD_PER_TABL5] end,
  [IAXCL_NCD_PER_TABL6] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXCL_NCD_PER_TABL6] end,
  [IAXCL_NCD_PER_TABL7] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IAXCL_NCD_PER_TABL7] end,
  [IAXCL_NCD_PER_TABL8] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXCL_NCD_PER_TABL8] end,
  [IAXCL_NCD_PER_TABL9] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXCL_NCD_PER_TABL9] end,
  [IAXCL_NCD_CLM_YR_TABL1] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXCL_NCD_CLM_YR_TABL1] end,
  [IAXCL_NCD_CLM_YR_TABL2] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXCL_NCD_CLM_YR_TABL2] end,
  [IAXCL_NCD_CLM_YR_TABL3] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXCL_NCD_CLM_YR_TABL3] end,
  [IAXCL_NCD_CLM_YR_TABL4] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXCL_NCD_CLM_YR_TABL4] end,
  [IAXCL_NCD_CLM_YR_TABL5] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXCL_NCD_CLM_YR_TABL5] end,
  [IAXCL_NCD_CLM_YR_TABL6] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXCL_NCD_CLM_YR_TABL6] end,
  [IAXCL_NCD_CLM_YR_TABL7] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXCL_NCD_CLM_YR_TABL7] end,
  [IAXCL_NCD_CLM_YR_TABL8] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXCL_NCD_CLM_YR_TABL8] end,
  [IAXCL_NCD_CLM_YR_TABL9] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IAXCL_NCD_CLM_YR_TABL9] end,
  [IAXCL_BLK_TYPE] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IAXCL_BLK_TYPE] end,
  [IAXCL_PIAM_TP] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IAXCL_PIAM_TP] end,
  [IAXCL_OTH_CLS] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IAXCL_OTH_CLS] end,
  [IAXCL_HK_MT] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXCL_HK_MT] end,
  [IAXCL_HK_MC] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXCL_HK_MC] end,
  [IAXCL_M_CLS_CD] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXCL_M_CLS_CD] end,
  [ZS_SDAV] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [ZS_SDAV] end,
  [IAXCL_RISK_TAB] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IAXCL_RISK_TAB] end,
  [IAXCL_COVG_TAB] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXCL_COVG_TAB] end,
  [HASALLOW] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [HASALLOW] end,
  [DEFUNCT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [DEFUNCT] end,
  [GRP_LIST] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [PROD_LIST] end   where [IAXCL_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXCL_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMCLCD]', @param2=@primarykey_text   End
end 
end 
