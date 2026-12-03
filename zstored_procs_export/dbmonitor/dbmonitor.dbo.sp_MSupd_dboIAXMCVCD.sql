-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMCVCD

create procedure [sp_MSupd_dboIAXMCVCD]
  @c1 varchar(6) = NULL,
  @c2 varchar(100) = NULL,
  @c3 varchar(2) = NULL,
  @c4 varchar(1) = NULL,
  @c5 varchar(4) = NULL,
  @c6 varchar(1) = NULL,
  @c7 varchar(8) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(1) = NULL,
  @c10 varchar(1) = NULL,
  @c11 varchar(1) = NULL,
  @c12 varchar(6) = NULL,
  @c13 numeric(15,2) = NULL,
  @c14 numeric(11,8) = NULL,
  @c15 varchar(6) = NULL,
  @c16 varchar(1) = NULL,
  @c17 varchar(1) = NULL,
  @c18 varchar(1) = NULL,
  @c19 varchar(2) = NULL,
  @c20 numeric(15,2) = NULL,
  @c21 numeric(11,8) = NULL,
  @c22 varchar(6) = NULL,
  @c23 varchar(1) = NULL,
  @c24 varchar(1) = NULL,
  @c25 varchar(1) = NULL,
  @c26 varchar(2) = NULL,
  @c27 varchar(8) = NULL,
  @c28 varchar(1) = NULL,
  @c29 varchar(2) = NULL,
  @c30 varchar(30) = NULL,
  @c31 varchar(8) = NULL,
  @c32 varchar(8) = NULL,
  @c33 numeric(6,0) = NULL,
  @c34 numeric(6,0) = NULL,
  @c35 varchar(1) = NULL,
  @c36 varchar(3) = NULL,
  @c37 varchar(8) = NULL,
  @c38 varchar(8) = NULL,
  @c39 numeric(6,0) = NULL,
  @c40 numeric(6,0) = NULL,
  @c41 varchar(1) = NULL,
  @c42 varchar(3) = NULL,
  @c43 varchar(8) = NULL,
  @c44 varchar(8) = NULL,
  @c45 numeric(6,0) = NULL,
  @c46 numeric(6,0) = NULL,
  @c47 varchar(1) = NULL,
  @c48 numeric(12,0) = NULL,
  @c49 numeric(6,0) = NULL,
  @c50 numeric(6,0) = NULL,
  @c51 varchar(1) = NULL,
  @c52 varchar(2) = NULL,
  @c53 numeric(11,8) = NULL,
  @c54 varchar(2) = NULL,
  @c55 varchar(6) = NULL,
  @c56 varchar(2) = NULL,
  @c57 varchar(1) = NULL,
  @c58 numeric(14,2) = NULL,
  @c59 varchar(1) = NULL,
  @c60 varchar(1) = NULL,
  @c61 varchar(1) = NULL,
  @c62 varchar(1) = NULL,
  @c63 numeric(10,7) = NULL,
  @c64 varchar(6) = NULL,
  @c65 varchar(1) = NULL,
  @c66 varchar(1) = NULL,
  @c67 varchar(2) = NULL,
  @c68 varchar(10) = NULL,
  @c69 varchar(4) = NULL,
  @c70 varchar(4) = NULL,
  @c71 varchar(1) = NULL,
  @c72 varchar(5) = NULL,
  @c73 varchar(2000) = NULL,
  @c74 varchar(2000) = NULL,
  @c75 varchar(60) = NULL,
  @c76 char(1) = NULL,
  @c77 char(1) = NULL,
  @c78 char(1) = NULL,
  @c79 varchar(1) = NULL,
  @pkc1 varchar(6) = NULL,
  @bitmap binary(10)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMCVCD] set
  [IAXCV_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXCV_CD] end,
  [IAXCV_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXCV_DC] end,
  [IAXCV_CAT] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXCV_CAT] end,
  [IAXCV_CD_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXCV_CD_TP] end,
  [IAXCV_CUR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXCV_CUR] end,
  [IAXCV_IN_EX_IND] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXCV_IN_EX_IND] end,
  [IAXCV_NM_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXCV_NM_CD] end,
  [IAXCV_INST_IND] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXCV_INST_IND] end,
  [IAXCV_CR_DR_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXCV_CR_DR_IND] end,
  [IAXCV_N_G_IND] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXCV_N_G_IND] end,
  [IAXCV_DISC_TP] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXCV_DISC_TP] end,
  [IAXCV_COMM_PNL_TAB] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXCV_COMM_PNL_TAB] end,
  [IAXCV_ACT_AMT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXCV_ACT_AMT] end,
  [IAXCV_ACT_PERC] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXCV_ACT_PERC] end,
  [IAXCV_ACT_LGC] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXCV_ACT_LGC] end,
  [IAXCV_ACT_RT_CAL] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXCV_ACT_RT_CAL] end,
  [IAXCV_ACT_CAL_OVR] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXCV_ACT_CAL_OVR] end,
  [IAXCV_ACT_RND_TP] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXCV_ACT_RND_TP] end,
  [IAXCV_ACT_RND_NR_UNIT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXCV_ACT_RND_NR_UNIT] end,
  [IAXCV_NOT_AMT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXCV_NOT_AMT] end,
  [IAXCV_NOT_PERC] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXCV_NOT_PERC] end,
  [IAXCV_NOT_LGC] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXCV_NOT_LGC] end,
  [IAXCV_NOT_RT_CAL] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXCV_NOT_RT_CAL] end,
  [IAXCV_NOT_CAL_OVR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXCV_NOT_CAL_OVR] end,
  [IAXCV_NOT_RND_TP] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXCV_NOT_RND_TP] end,
  [IAXCV_NOT_RND_NR_UNT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXCV_NOT_RND_NR_UNT] end,
  [IAXCV_GPCD] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXCV_GPCD] end,
  [IAXCV_FAC_COMP_IND] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXCV_FAC_COMP_IND] end,
  [IAXCV_WEIGHT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXCV_WEIGHT] end,
  [IAXCV_ENT_ID] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXCV_ENT_ID] end,
  [IAXCV_ENT_TRM_ID] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXCV_ENT_TRM_ID] end,
  [IAXCV_ENT_FNC_ID] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXCV_ENT_FNC_ID] end,
  [IAXCV_ENT_DT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXCV_ENT_DT] end,
  [IAXCV_ENT_TM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXCV_ENT_TM] end,
  [IAXCV_ENT_MOD] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXCV_ENT_MOD] end,
  [IAXCV_AUT_ID1] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXCV_AUT_ID1] end,
  [IAXCV_AUT_TRM1] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXCV_AUT_TRM1] end,
  [IAXCV_AUT_FNC1] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXCV_AUT_FNC1] end,
  [IAXCV_AUT_DT1] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXCV_AUT_DT1] end,
  [IAXCV_AUT_TM1] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXCV_AUT_TM1] end,
  [IAXCV_AUT_MOD1] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXCV_AUT_MOD1] end,
  [IAXCV_AUT_ID2] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXCV_AUT_ID2] end,
  [IAXCV_AUT_TRM2] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXCV_AUT_TRM2] end,
  [IAXCV_AUT_FNC2] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXCV_AUT_FNC2] end,
  [IAXCV_AUT_DT2] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXCV_AUT_DT2] end,
  [IAXCV_AUT_TM2] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXCV_AUT_TM2] end,
  [IAXCV_AUT_MOD2] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXCV_AUT_MOD2] end,
  [IAXCV_TRANS_ID] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXCV_TRANS_ID] end,
  [IAXCV_EFF_DT] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IAXCV_EFF_DT] end,
  [IAXCV_EFF_TM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXCV_EFF_TM] end,
  [IAXCV_ADJ_FLG] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXCV_ADJ_FLG] end,
  [IAXCV_SUBCAT] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXCV_SUBCAT] end,
  [IAXCV_ADJ_PER] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXCV_ADJ_PER] end,
  [IAXCV_CAL_BASIS] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXCV_CAL_BASIS] end,
  [IAXCV_OTH_COVG] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXCV_OTH_COVG] end,
  [IAXCV_RND_TO_PL] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXCV_RND_TO_PL] end,
  [IAXCV_RND_TP] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXCV_RND_TP] end,
  [IAXCV_MIN_PREM] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXCV_MIN_PREM] end,
  [IAXCV_PIAM_TP] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXCV_PIAM_TP] end,
  [IAXCV_GST_TP] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IAXCV_GST_TP] end,
  [IAXCV_LEVEL] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IAXCV_LEVEL] end,
  [IAXCV_SI_BASIS_TP] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IAXCV_SI_BASIS_TP] end,
  [IAXCV_SI_BASIS_PER] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IAXCV_SI_BASIS_PER] end,
  [IAXCV_SI_BASIS_COVG] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXCV_SI_BASIS_COVG] end,
  [IAXCV_REG_NO] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXCV_REG_NO] end,
  [IAXCV_RI_COVG_IND] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXCV_RI_COVG_IND] end,
  [IAXCV_RI_BENEFIT_GP] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IAXCV_RI_BENEFIT_GP] end,
  [ZS_SDAV] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [ZS_SDAV] end,
  [IAXCV_SI_LABEL] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXCV_SI_LABEL] end,
  [IAXCV_LIMIT_LABEL] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IAXCV_LIMIT_LABEL] end,
  [DEFUNCT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [PROD_LIST] end,
  [IAXCV_DC2] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IAXCV_DC2] end,
  [IAXCV_FGH_ACTIVE_FLAG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IAXCV_FGH_ACTIVE_FLAG] end,
  [IAXCV_FGH_REINSTMT_FLAG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IAXCV_FGH_REINSTMT_FLAG] end,
  [IAXCV_FGH_HEALTH_FLAG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IAXCV_FGH_HEALTH_FLAG] end,
  [IAXCV_COINS_RCVR_IND] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IAXCV_COINS_RCVR_IND] end   where [IAXCV_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXCV_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMCVCD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMCVCD] set
  [IAXCV_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXCV_DC] end,
  [IAXCV_CAT] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXCV_CAT] end,
  [IAXCV_CD_TP] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXCV_CD_TP] end,
  [IAXCV_CUR] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXCV_CUR] end,
  [IAXCV_IN_EX_IND] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXCV_IN_EX_IND] end,
  [IAXCV_NM_CD] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXCV_NM_CD] end,
  [IAXCV_INST_IND] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXCV_INST_IND] end,
  [IAXCV_CR_DR_IND] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXCV_CR_DR_IND] end,
  [IAXCV_N_G_IND] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXCV_N_G_IND] end,
  [IAXCV_DISC_TP] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXCV_DISC_TP] end,
  [IAXCV_COMM_PNL_TAB] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXCV_COMM_PNL_TAB] end,
  [IAXCV_ACT_AMT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXCV_ACT_AMT] end,
  [IAXCV_ACT_PERC] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXCV_ACT_PERC] end,
  [IAXCV_ACT_LGC] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXCV_ACT_LGC] end,
  [IAXCV_ACT_RT_CAL] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXCV_ACT_RT_CAL] end,
  [IAXCV_ACT_CAL_OVR] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXCV_ACT_CAL_OVR] end,
  [IAXCV_ACT_RND_TP] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXCV_ACT_RND_TP] end,
  [IAXCV_ACT_RND_NR_UNIT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXCV_ACT_RND_NR_UNIT] end,
  [IAXCV_NOT_AMT] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXCV_NOT_AMT] end,
  [IAXCV_NOT_PERC] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXCV_NOT_PERC] end,
  [IAXCV_NOT_LGC] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXCV_NOT_LGC] end,
  [IAXCV_NOT_RT_CAL] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXCV_NOT_RT_CAL] end,
  [IAXCV_NOT_CAL_OVR] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXCV_NOT_CAL_OVR] end,
  [IAXCV_NOT_RND_TP] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXCV_NOT_RND_TP] end,
  [IAXCV_NOT_RND_NR_UNT] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXCV_NOT_RND_NR_UNT] end,
  [IAXCV_GPCD] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXCV_GPCD] end,
  [IAXCV_FAC_COMP_IND] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXCV_FAC_COMP_IND] end,
  [IAXCV_WEIGHT] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXCV_WEIGHT] end,
  [IAXCV_ENT_ID] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXCV_ENT_ID] end,
  [IAXCV_ENT_TRM_ID] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXCV_ENT_TRM_ID] end,
  [IAXCV_ENT_FNC_ID] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXCV_ENT_FNC_ID] end,
  [IAXCV_ENT_DT] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXCV_ENT_DT] end,
  [IAXCV_ENT_TM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXCV_ENT_TM] end,
  [IAXCV_ENT_MOD] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXCV_ENT_MOD] end,
  [IAXCV_AUT_ID1] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXCV_AUT_ID1] end,
  [IAXCV_AUT_TRM1] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXCV_AUT_TRM1] end,
  [IAXCV_AUT_FNC1] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXCV_AUT_FNC1] end,
  [IAXCV_AUT_DT1] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXCV_AUT_DT1] end,
  [IAXCV_AUT_TM1] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXCV_AUT_TM1] end,
  [IAXCV_AUT_MOD1] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXCV_AUT_MOD1] end,
  [IAXCV_AUT_ID2] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXCV_AUT_ID2] end,
  [IAXCV_AUT_TRM2] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXCV_AUT_TRM2] end,
  [IAXCV_AUT_FNC2] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXCV_AUT_FNC2] end,
  [IAXCV_AUT_DT2] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXCV_AUT_DT2] end,
  [IAXCV_AUT_TM2] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXCV_AUT_TM2] end,
  [IAXCV_AUT_MOD2] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXCV_AUT_MOD2] end,
  [IAXCV_TRANS_ID] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXCV_TRANS_ID] end,
  [IAXCV_EFF_DT] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IAXCV_EFF_DT] end,
  [IAXCV_EFF_TM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXCV_EFF_TM] end,
  [IAXCV_ADJ_FLG] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXCV_ADJ_FLG] end,
  [IAXCV_SUBCAT] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXCV_SUBCAT] end,
  [IAXCV_ADJ_PER] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXCV_ADJ_PER] end,
  [IAXCV_CAL_BASIS] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXCV_CAL_BASIS] end,
  [IAXCV_OTH_COVG] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXCV_OTH_COVG] end,
  [IAXCV_RND_TO_PL] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXCV_RND_TO_PL] end,
  [IAXCV_RND_TP] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXCV_RND_TP] end,
  [IAXCV_MIN_PREM] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXCV_MIN_PREM] end,
  [IAXCV_PIAM_TP] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXCV_PIAM_TP] end,
  [IAXCV_GST_TP] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IAXCV_GST_TP] end,
  [IAXCV_LEVEL] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IAXCV_LEVEL] end,
  [IAXCV_SI_BASIS_TP] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IAXCV_SI_BASIS_TP] end,
  [IAXCV_SI_BASIS_PER] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IAXCV_SI_BASIS_PER] end,
  [IAXCV_SI_BASIS_COVG] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXCV_SI_BASIS_COVG] end,
  [IAXCV_REG_NO] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXCV_REG_NO] end,
  [IAXCV_RI_COVG_IND] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXCV_RI_COVG_IND] end,
  [IAXCV_RI_BENEFIT_GP] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IAXCV_RI_BENEFIT_GP] end,
  [ZS_SDAV] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [ZS_SDAV] end,
  [IAXCV_SI_LABEL] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXCV_SI_LABEL] end,
  [IAXCV_LIMIT_LABEL] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IAXCV_LIMIT_LABEL] end,
  [DEFUNCT] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [HASALLOW] end,
  [GRP_LIST] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [GRP_LIST] end,
  [PROD_LIST] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [PROD_LIST] end,
  [IAXCV_DC2] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IAXCV_DC2] end,
  [IAXCV_FGH_ACTIVE_FLAG] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IAXCV_FGH_ACTIVE_FLAG] end,
  [IAXCV_FGH_REINSTMT_FLAG] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IAXCV_FGH_REINSTMT_FLAG] end,
  [IAXCV_FGH_HEALTH_FLAG] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IAXCV_FGH_HEALTH_FLAG] end,
  [IAXCV_COINS_RCVR_IND] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IAXCV_COINS_RCVR_IND] end   where [IAXCV_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXCV_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMCVCD]', @param2=@primarykey_text   End
end 
end 
