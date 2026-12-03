-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIAXMPROD

create procedure [sp_MSupd_dboIAXMPROD]
  @c1 varchar(4) = NULL,
  @c2 varchar(256) = NULL,
  @c3 varchar(4) = NULL,
  @c4 varchar(1) = NULL,
  @c5 varchar(1) = NULL,
  @c6 varchar(4) = NULL,
  @c7 varchar(1) = NULL,
  @c8 varchar(1) = NULL,
  @c9 varchar(30) = NULL,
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
  @c21 varchar(3) = NULL,
  @c22 varchar(8) = NULL,
  @c23 varchar(8) = NULL,
  @c24 numeric(6,0) = NULL,
  @c25 numeric(6,0) = NULL,
  @c26 varchar(1) = NULL,
  @c27 numeric(12,0) = NULL,
  @c28 numeric(6,0) = NULL,
  @c29 numeric(6,0) = NULL,
  @c30 varchar(1) = NULL,
  @c31 varchar(8) = NULL,
  @c32 varchar(8) = NULL,
  @c33 varchar(1) = NULL,
  @c34 varchar(1) = NULL,
  @c35 varchar(1) = NULL,
  @c36 varchar(1) = NULL,
  @c37 varchar(1) = NULL,
  @c38 varchar(6) = NULL,
  @c39 varchar(2) = NULL,
  @c40 varchar(1) = NULL,
  @c41 varchar(1) = NULL,
  @c42 numeric(4,2) = NULL,
  @c43 numeric(2,0) = NULL,
  @c44 varchar(1) = NULL,
  @c45 numeric(4,2) = NULL,
  @c46 varchar(1) = NULL,
  @c47 varchar(1) = NULL,
  @c48 varchar(1) = NULL,
  @c49 varchar(10) = NULL,
  @c50 varchar(4) = NULL,
  @c51 varchar(4) = NULL,
  @c52 varchar(8) = NULL,
  @c53 varchar(30) = NULL,
  @c54 varchar(30) = NULL,
  @c55 varchar(30) = NULL,
  @c56 varchar(1) = NULL,
  @c57 numeric(4,2) = NULL,
  @c58 varchar(1) = NULL,
  @c59 varchar(1) = NULL,
  @c60 varchar(1) = NULL,
  @c61 varchar(5) = NULL,
  @c62 varchar(2000) = NULL,
  @c63 varchar(2000) = NULL,
  @c64 varchar(256) = NULL,
  @c65 char(1) = NULL,
  @c66 varchar(25) = NULL,
  @c67 numeric(6,0) = NULL,
  @c68 numeric(6,0) = NULL,
  @c69 varchar(1) = NULL,
  @c70 varchar(max) = NULL,
  @pkc1 varchar(4) = NULL,
  @bitmap binary(9)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1)  begin 
update [FGEN_SG].[IAXMPROD] set
  [IAXPD_CD] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IAXPD_CD] end,
  [IAXPD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXPD_DC] end,
  [IAXPD_TP] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXPD_TP] end,
  [IAXPD_ISS_DT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXPD_ISS_DT] end,
  [IAXPD_ACC_DT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXPD_ACC_DT] end,
  [IAXPD_CL_GP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXPD_CL_GP] end,
  [IAXPD_NO_EFF_DT_VAL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXPD_NO_EFF_DT_VAL] end,
  [IAXPD_CERT_POL_REN_IND] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXPD_CERT_POL_REN_IND] end,
  [IAXPD_ENT_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXPD_ENT_ID] end,
  [IAXPD_ENT_TRM_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXPD_ENT_TRM_ID] end,
  [IAXPD_ENT_FNC_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXPD_ENT_FNC_ID] end,
  [IAXPD_ENT_DT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXPD_ENT_DT] end,
  [IAXPD_ENT_TM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXPD_ENT_TM] end,
  [IAXPD_ENT_MOD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXPD_ENT_MOD] end,
  [IAXPD_AUT_ID1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXPD_AUT_ID1] end,
  [IAXPD_AUT_TRM1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXPD_AUT_TRM1] end,
  [IAXPD_AUT_FNC1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXPD_AUT_FNC1] end,
  [IAXPD_AUT_DT1] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXPD_AUT_DT1] end,
  [IAXPD_AUT_TM1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXPD_AUT_TM1] end,
  [IAXPD_AUT_MOD1] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXPD_AUT_MOD1] end,
  [IAXPD_AUT_ID2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXPD_AUT_ID2] end,
  [IAXPD_AUT_TRM2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXPD_AUT_TRM2] end,
  [IAXPD_AUT_FNC2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXPD_AUT_FNC2] end,
  [IAXPD_AUT_DT2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXPD_AUT_DT2] end,
  [IAXPD_AUT_TM2] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXPD_AUT_TM2] end,
  [IAXPD_AUT_MOD2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXPD_AUT_MOD2] end,
  [IAXPD_TRANS_ID] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXPD_TRANS_ID] end,
  [IAXPD_EFF_DT] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXPD_EFF_DT] end,
  [IAXPD_EFF_TM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXPD_EFF_TM] end,
  [IAXPD_BDI_FLG] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXPD_BDI_FLG] end,
  [IAXPD_SHT_TERM_TABLE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXPD_SHT_TERM_TABLE] end,
  [IAXPD_SHT_TERM_CAN_TABLE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXPD_SHT_TERM_CAN_TABLE] end,
  [IAXPD_COVER_NOTE_FLG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXPD_COVER_NOTE_FLG] end,
  [IAXPD_STAT_CLASS] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXPD_STAT_CLASS] end,
  [IAXPD_RN_CP_TEXT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXPD_RN_CP_TEXT] end,
  [IAXPD_RN_ANNUAL_FLG] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXPD_RN_ANNUAL_FLG] end,
  [IAXPD_RN_CV_EXT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXPD_RN_CV_EXT] end,
  [IAXPD_DOC_GP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXPD_DOC_GP] end,
  [IAXPD_TERM] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXPD_TERM] end,
  [IAXPD_RN_FLG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXPD_RN_FLG] end,
  [IAXPD_EPI_METHOD] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXPD_EPI_METHOD] end,
  [IAXPD_FLAT_X] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXPD_FLAT_X] end,
  [IAXPD_NO_MTH] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXPD_NO_MTH] end,
  [IAXPD_DEDUCT_BASIS] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXPD_DEDUCT_BASIS] end,
  [IAXPD_DEDUCT_X] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXPD_DEDUCT_X] end,
  [IAXPD_DED_FLAG] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXPD_DED_FLAG] end,
  [IAXPD_TEXT_FLG] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXPD_TEXT_FLG] end,
  [IAXPD_GL_DT_FLG] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXPD_GL_DT_FLG] end,
  [ZS_SDAV] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [ZS_SDAV] end,
  [IAXPD_YTD_FLG] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXPD_YTD_FLG] end,
  [IAXPD_MODE_RULE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXPD_MODE_RULE] end,
  [IAXPD_FORM_ID] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXPD_FORM_ID] end,
  [IAXPD_SINGLE_ITM_SCR] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXPD_SINGLE_ITM_SCR] end,
  [IAXPD_MULTI_ITM_SCR] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXPD_MULTI_ITM_SCR] end,
  [IAXPD_GROUP_SCR] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXPD_GROUP_SCR] end,
  [IAXPD_RI_DEDUCT_BASIS] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXPD_RI_DEDUCT_BASIS] end,
  [IAXPD_RI_DEDUCT_X] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXPD_RI_DEDUCT_X] end,
  [IAXPD_RI_DED_FLAG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXPD_RI_DED_FLAG] end,
  [IAXPD_RI_YTD_FLG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXPD_RI_YTD_FLG] end,
  [DEFUNCT] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [PROD_LIST] end,
  [GRP_LIST] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [GRP_LIST] end,
  [IAXPD_DC2] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXPD_DC2] end,
  [IAXPD_FGH_HEALTH_FLAG] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXPD_FGH_HEALTH_FLAG] end,
  [IAXPD_RATING_TYPE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXPD_RATING_TYPE] end,
  [IAXPD_EXP_DT] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IAXPD_EXP_DT] end,
  [IAXPD_EXP_TM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IAXPD_EXP_TM] end,
  [IAXPD_TRAVEL_FLAG] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXPD_TRAVEL_FLAG] end,
  [IAXPD_JSON_STRING] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IAXPD_JSON_STRING] end   where [IAXPD_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXPD_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMPROD]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IAXMPROD] set
  [IAXPD_DC] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IAXPD_DC] end,
  [IAXPD_TP] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IAXPD_TP] end,
  [IAXPD_ISS_DT] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IAXPD_ISS_DT] end,
  [IAXPD_ACC_DT] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IAXPD_ACC_DT] end,
  [IAXPD_CL_GP] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IAXPD_CL_GP] end,
  [IAXPD_NO_EFF_DT_VAL] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IAXPD_NO_EFF_DT_VAL] end,
  [IAXPD_CERT_POL_REN_IND] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IAXPD_CERT_POL_REN_IND] end,
  [IAXPD_ENT_ID] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IAXPD_ENT_ID] end,
  [IAXPD_ENT_TRM_ID] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IAXPD_ENT_TRM_ID] end,
  [IAXPD_ENT_FNC_ID] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IAXPD_ENT_FNC_ID] end,
  [IAXPD_ENT_DT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IAXPD_ENT_DT] end,
  [IAXPD_ENT_TM] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IAXPD_ENT_TM] end,
  [IAXPD_ENT_MOD] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IAXPD_ENT_MOD] end,
  [IAXPD_AUT_ID1] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IAXPD_AUT_ID1] end,
  [IAXPD_AUT_TRM1] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IAXPD_AUT_TRM1] end,
  [IAXPD_AUT_FNC1] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IAXPD_AUT_FNC1] end,
  [IAXPD_AUT_DT1] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IAXPD_AUT_DT1] end,
  [IAXPD_AUT_TM1] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IAXPD_AUT_TM1] end,
  [IAXPD_AUT_MOD1] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IAXPD_AUT_MOD1] end,
  [IAXPD_AUT_ID2] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IAXPD_AUT_ID2] end,
  [IAXPD_AUT_TRM2] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IAXPD_AUT_TRM2] end,
  [IAXPD_AUT_FNC2] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IAXPD_AUT_FNC2] end,
  [IAXPD_AUT_DT2] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IAXPD_AUT_DT2] end,
  [IAXPD_AUT_TM2] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IAXPD_AUT_TM2] end,
  [IAXPD_AUT_MOD2] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IAXPD_AUT_MOD2] end,
  [IAXPD_TRANS_ID] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IAXPD_TRANS_ID] end,
  [IAXPD_EFF_DT] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IAXPD_EFF_DT] end,
  [IAXPD_EFF_TM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IAXPD_EFF_TM] end,
  [IAXPD_BDI_FLG] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IAXPD_BDI_FLG] end,
  [IAXPD_SHT_TERM_TABLE] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IAXPD_SHT_TERM_TABLE] end,
  [IAXPD_SHT_TERM_CAN_TABLE] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IAXPD_SHT_TERM_CAN_TABLE] end,
  [IAXPD_COVER_NOTE_FLG] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IAXPD_COVER_NOTE_FLG] end,
  [IAXPD_STAT_CLASS] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IAXPD_STAT_CLASS] end,
  [IAXPD_RN_CP_TEXT] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IAXPD_RN_CP_TEXT] end,
  [IAXPD_RN_ANNUAL_FLG] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IAXPD_RN_ANNUAL_FLG] end,
  [IAXPD_RN_CV_EXT] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IAXPD_RN_CV_EXT] end,
  [IAXPD_DOC_GP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IAXPD_DOC_GP] end,
  [IAXPD_TERM] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IAXPD_TERM] end,
  [IAXPD_RN_FLG] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IAXPD_RN_FLG] end,
  [IAXPD_EPI_METHOD] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IAXPD_EPI_METHOD] end,
  [IAXPD_FLAT_X] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IAXPD_FLAT_X] end,
  [IAXPD_NO_MTH] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IAXPD_NO_MTH] end,
  [IAXPD_DEDUCT_BASIS] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IAXPD_DEDUCT_BASIS] end,
  [IAXPD_DEDUCT_X] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IAXPD_DEDUCT_X] end,
  [IAXPD_DED_FLAG] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IAXPD_DED_FLAG] end,
  [IAXPD_TEXT_FLG] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IAXPD_TEXT_FLG] end,
  [IAXPD_GL_DT_FLG] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IAXPD_GL_DT_FLG] end,
  [ZS_SDAV] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [ZS_SDAV] end,
  [IAXPD_YTD_FLG] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IAXPD_YTD_FLG] end,
  [IAXPD_MODE_RULE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IAXPD_MODE_RULE] end,
  [IAXPD_FORM_ID] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IAXPD_FORM_ID] end,
  [IAXPD_SINGLE_ITM_SCR] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IAXPD_SINGLE_ITM_SCR] end,
  [IAXPD_MULTI_ITM_SCR] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IAXPD_MULTI_ITM_SCR] end,
  [IAXPD_GROUP_SCR] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IAXPD_GROUP_SCR] end,
  [IAXPD_RI_DEDUCT_BASIS] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IAXPD_RI_DEDUCT_BASIS] end,
  [IAXPD_RI_DEDUCT_X] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IAXPD_RI_DEDUCT_X] end,
  [IAXPD_RI_DED_FLAG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IAXPD_RI_DED_FLAG] end,
  [IAXPD_RI_YTD_FLG] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IAXPD_RI_YTD_FLG] end,
  [DEFUNCT] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [DEFUNCT] end,
  [HASALLOW] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [HASALLOW] end,
  [PROD_LIST] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [PROD_LIST] end,
  [GRP_LIST] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [GRP_LIST] end,
  [IAXPD_DC2] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IAXPD_DC2] end,
  [IAXPD_FGH_HEALTH_FLAG] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IAXPD_FGH_HEALTH_FLAG] end,
  [IAXPD_RATING_TYPE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IAXPD_RATING_TYPE] end,
  [IAXPD_EXP_DT] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IAXPD_EXP_DT] end,
  [IAXPD_EXP_TM] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IAXPD_EXP_TM] end,
  [IAXPD_TRAVEL_FLAG] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IAXPD_TRAVEL_FLAG] end,
  [IAXPD_JSON_STRING] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IAXPD_JSON_STRING] end   where [IAXPD_CD] = @pkc1
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IAXPD_CD] = ' + convert(nvarchar(100),@pkc1,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IAXMPROD]', @param2=@primarykey_text   End
end 
end 
