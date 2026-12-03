-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL3

create procedure [sp_MSupd_dboIUMPL3]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(5) = NULL,
  @c4 varchar(2) = NULL,
  @c5 varchar(6) = NULL,
  @c6 numeric(5,0) = NULL,
  @c7 numeric(21,6) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 numeric(21,6) = NULL,
  @c10 numeric(21,6) = NULL,
  @c11 numeric(21,6) = NULL,
  @c12 numeric(21,6) = NULL,
  @c13 float = NULL,
  @c14 numeric(13,8) = NULL,
  @c15 numeric(13,8) = NULL,
  @c16 numeric(13,8) = NULL,
  @c17 numeric(21,6) = NULL,
  @c18 numeric(21,6) = NULL,
  @c19 varchar(300) = NULL,
  @c20 numeric(21,6) = NULL,
  @c21 numeric(21,6) = NULL,
  @c22 varchar(2) = NULL,
  @c23 numeric(21,6) = NULL,
  @c24 numeric(21,6) = NULL,
  @c25 varchar(1) = NULL,
  @c26 varchar(1) = NULL,
  @c27 varchar(1) = NULL,
  @c28 numeric(15,0) = NULL,
  @c29 varchar(30) = NULL,
  @c30 varchar(2) = NULL,
  @c31 varchar(2) = NULL,
  @c32 varchar(1) = NULL,
  @c33 varchar(12) = NULL,
  @c34 numeric(13,8) = NULL,
  @c35 numeric(13,8) = NULL,
  @c36 numeric(12,8) = NULL,
  @c37 varchar(1) = NULL,
  @c38 varchar(1) = NULL,
  @c39 numeric(21,6) = NULL,
  @c40 numeric(21,6) = NULL,
  @c41 varchar(4) = NULL,
  @c42 numeric(21,6) = NULL,
  @c43 varchar(1) = NULL,
  @c44 varchar(4) = NULL,
  @c45 numeric(21,6) = NULL,
  @c46 numeric(21,6) = NULL,
  @c47 numeric(21,6) = NULL,
  @c48 numeric(21,6) = NULL,
  @c49 numeric(21,6) = NULL,
  @c50 numeric(21,6) = NULL,
  @c51 numeric(1,0) = NULL,
  @c52 numeric(1,0) = NULL,
  @c53 numeric(1,0) = NULL,
  @c54 varchar(1) = NULL,
  @c55 numeric(21,6) = NULL,
  @c56 numeric(7,4) = NULL,
  @c57 varchar(4) = NULL,
  @c58 varchar(1) = NULL,
  @c59 varchar(4) = NULL,
  @c60 numeric(12,6) = NULL,
  @c61 varchar(4) = NULL,
  @c62 numeric(12,6) = NULL,
  @c63 numeric(21,6) = NULL,
  @c64 numeric(21,6) = NULL,
  @c65 numeric(21,6) = NULL,
  @c66 numeric(21,6) = NULL,
  @c67 numeric(21,6) = NULL,
  @c68 numeric(21,6) = NULL,
  @c69 numeric(21,6) = NULL,
  @c70 numeric(21,6) = NULL,
  @c71 numeric(21,6) = NULL,
  @c72 numeric(21,6) = NULL,
  @c73 numeric(21,6) = NULL,
  @c74 numeric(21,6) = NULL,
  @c75 numeric(21,6) = NULL,
  @c76 numeric(21,6) = NULL,
  @c77 numeric(21,6) = NULL,
  @c78 numeric(21,6) = NULL,
  @c79 numeric(21,6) = NULL,
  @c80 numeric(21,6) = NULL,
  @c81 numeric(6,0) = NULL,
  @c82 varchar(4) = NULL,
  @c83 numeric(21,6) = NULL,
  @c84 varchar(4) = NULL,
  @c85 varchar(4) = NULL,
  @c86 numeric(21,6) = NULL,
  @c87 varchar(10) = NULL,
  @c88 numeric(21,6) = NULL,
  @c89 varchar(10) = NULL,
  @c90 numeric(21,6) = NULL,
  @c91 numeric(21,6) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(5) = NULL,
  @pkc4 varchar(2) = NULL,
  @pkc5 varchar(6) = NULL,
  @bitmap binary(12)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,1,1) & 8 = 8) or   (substring(@bitmap,1,1) & 16 = 16)  begin 
update [FGEN_SG].[IUMPL3] set
  [IUWP3_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP3_POL_NO] end,
  [IUWP3_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP3_POL_ENDT_NO] end,
  [IUWP3_ITEM_NO] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP3_ITEM_NO] end,
  [IUWP3_SECT_NO] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP3_SECT_NO] end,
  [IUWP3_COVG_CD] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP3_COVG_CD] end,
  [IUWP3_COVG_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP3_COVG_SEQ] end,
  [IUWP3_OLD_CUM_SI] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP3_OLD_CUM_SI] end,
  [IUWP3_OLD_CUM_PREM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP3_OLD_CUM_PREM] end,
  [IUWP3_INCR_SI] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP3_INCR_SI] end,
  [IUWP3_OWN_INCR_SI] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP3_OWN_INCR_SI] end,
  [IUWP3_INCR_PREM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP3_INCR_PREM] end,
  [IUWP3_OWN_INCR_PREM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP3_OWN_INCR_PREM] end,
  [IUWP3_RT_U] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP3_RT_U] end,
  [IUWP3_RT_S] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP3_RT_S] end,
  [IUWP3_LOAD_U] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP3_LOAD_U] end,
  [IUWP3_LOAD_S] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP3_LOAD_S] end,
  [IUWP3_AMT_U] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP3_AMT_U] end,
  [IUWP3_AMT_S] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP3_AMT_S] end,
  [IUWP3_RT_TXT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP3_RT_TXT] end,
  [IUWP3_BASIS] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP3_BASIS] end,
  [IUWP3_PRM_UNEXP] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP3_PRM_UNEXP] end,
  [IUWP3_RT_TYPE] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP3_RT_TYPE] end,
  [IUWP3_NEW_PREM_U] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP3_NEW_PREM_U] end,
  [IUWP3_NEW_PREM_S] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP3_NEW_PREM_S] end,
  [IUWP3_RECALC_FLG] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP3_RECALC_FLG] end,
  [IUWP3_OVR_FLG] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP3_OVR_FLG] end,
  [IUWP3_DEDUCTIBLE_TYPE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP3_DEDUCTIBLE_TYPE] end,
  [IUWP3_DEDUCTIBLE_AMT] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP3_DEDUCTIBLE_AMT] end,
  [IUWP3_REASON] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP3_REASON] end,
  [IUWP3_CAT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP3_CAT] end,
  [IUWP3_SUBCAT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP3_SUBCAT] end,
  [IUWP3_DRCR_IND] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP3_DRCR_IND] end,
  [IUWP3_NM_CD] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP3_NM_CD] end,
  [IUWP3_FINAL_RT_U] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP3_FINAL_RT_U] end,
  [IUWP3_FINAL_RT_S] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP3_FINAL_RT_S] end,
  [IUWP3_COVG_LOAD_S] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP3_COVG_LOAD_S] end,
  [IUWP3_FIRST_TIME] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP3_FIRST_TIME] end,
  [IUWP3_IN_EX_IND] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP3_IN_EX_IND] end,
  [IUWP3_OWN_NEW_PREM_U] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP3_OWN_NEW_PREM_U] end,
  [IUWP3_OWN_NEW_PREM_S] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP3_OWN_NEW_PREM_S] end,
  [IUWP3_CATAST_ZONE] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP3_CATAST_ZONE] end,
  [IUWP3_LIMIT] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP3_LIMIT] end,
  [IUWP3_UNLIMIT_SI] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP3_UNLIMIT_SI] end,
  [IUWP3_DED_CODE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP3_DED_CODE] end,
  [IUWP3_OLD_ANNUAL_PRM] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP3_OLD_ANNUAL_PRM] end,
  [IUWP3_OWN_OLD_ANNUAL_PRM] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP3_OWN_OLD_ANNUAL_PRM] end,
  [IUWP3_OLD_MODAL_PRM] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP3_OLD_MODAL_PRM] end,
  [IUWP3_OWN_OLD_MODAL_PRM] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP3_OWN_OLD_MODAL_PRM] end,
  [IUWP3_NEW_MODAL_PRM] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP3_NEW_MODAL_PRM] end,
  [IUWP3_OWN_NEW_MODAL_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP3_OWN_NEW_MODAL_PRM] end,
  [IUWP3_RATE_VERS_FLG] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP3_RATE_VERS_FLG] end,
  [IUWP3_LAST_LOAD_REC] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP3_LAST_LOAD_REC] end,
  [IUWP3_UNIT] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP3_UNIT] end,
  [IUWP3_SI_TP] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP3_SI_TP] end,
  [IUWP3_AGREE_VAL] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP3_AGREE_VAL] end,
  [IUWP3_SELF_INS_PERC] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP3_SELF_INS_PERC] end,
  [IUWP3_LOAD_FLG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP3_LOAD_FLG] end,
  [IUWP3_IDV_FLG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP3_IDV_FLG] end,
  [IUWP3_PREM_CURR] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP3_PREM_CURR] end,
  [IUWP3_PREM_CURR_RATE] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP3_PREM_CURR_RATE] end,
  [IUWP3_SI_CURR] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP3_SI_CURR] end,
  [IUWP3_SI_CURR_RATE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP3_SI_CURR_RATE] end,
  [IUWP3_OLD_CUM_SI_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP3_OLD_CUM_SI_BASE] end,
  [IUWP3_INCR_SI_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP3_INCR_SI_BASE] end,
  [IUWP3_OWN_INCR_SI_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IUWP3_OWN_INCR_SI_BASE] end,
  [IUWP3_OLD_CUM_PREM_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IUWP3_OLD_CUM_PREM_BASE] end,
  [IUWP3_INCR_PREM_BASE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP3_INCR_PREM_BASE] end,
  [IUWP3_OWN_INCR_PREM_BASE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP3_OWN_INCR_PREM_BASE] end,
  [IUWP3_NEW_PREM_U_BASE] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP3_NEW_PREM_U_BASE] end,
  [IUWP3_NEW_PREM_S_BASE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP3_NEW_PREM_S_BASE] end,
  [IUWP3_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP3_OLD_ANNUAL_PRM_BASE] end,
  [IUWP3_OWN_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP3_OWN_OLD_ANNUAL_PRM_BASE] end,
  [IUWP3_OLD_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP3_OLD_MODAL_PRM_BASE] end,
  [IUWP3_OWN_OLD_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP3_OWN_OLD_MODAL_PRM_BASE] end,
  [IUWP3_NEW_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP3_NEW_MODAL_PRM_BASE] end,
  [IUWP3_OWN_NEW_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP3_OWN_NEW_MODAL_PRM_BASE] end,
  [IUWP3_PRM_UNEXP_BASE] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP3_PRM_UNEXP_BASE] end,
  [IUWP3_AMT_U_BASE] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP3_AMT_U_BASE] end,
  [IUWP3_AMT_S_BASE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP3_AMT_S_BASE] end,
  [IUWP3_AGREE_VAL_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP3_AGREE_VAL_BASE] end,
  [IUWP3_EFF_DATE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP3_EFF_DATE] end,
  [IUWP3_EXCESS_CODE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP3_EXCESS_CODE] end,
  [IUWP3_EXCESS_AMT] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP3_EXCESS_AMT] end,
  [IUWFGH_PLN_CD] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWFGH_PLN_CD] end,
  [IUWFGH_COB_CD] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWFGH_COB_CD] end,
  [IUWFGH_BENF_LMT1] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWFGH_BENF_LMT1] end,
  [IUWFGH_BENF_LMT1_TYPE] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWFGH_BENF_LMT1_TYPE] end,
  [IUWFGH_BENF_LMT2] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWFGH_BENF_LMT2] end,
  [IUWFGH_BENF_LMT2_TYPE] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWFGH_BENF_LMT2_TYPE] end,
  [IUWFGH_CO_PYMT] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWFGH_CO_PYMT] end,
  [IUWFGH_DEDUCTIBLES] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWFGH_DEDUCTIBLES] end   where [IUWP3_POL_NO] = @pkc1
  and [IUWP3_POL_ENDT_NO] = @pkc2
  and [IUWP3_ITEM_NO] = @pkc3
  and [IUWP3_SECT_NO] = @pkc4
  and [IUWP3_COVG_CD] = @pkc5
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP3_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_COVG_CD] = ' + convert(nvarchar(100),@pkc5,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL3]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL3] set
  [IUWP3_COVG_SEQ] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP3_COVG_SEQ] end,
  [IUWP3_OLD_CUM_SI] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP3_OLD_CUM_SI] end,
  [IUWP3_OLD_CUM_PREM] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP3_OLD_CUM_PREM] end,
  [IUWP3_INCR_SI] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP3_INCR_SI] end,
  [IUWP3_OWN_INCR_SI] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP3_OWN_INCR_SI] end,
  [IUWP3_INCR_PREM] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP3_INCR_PREM] end,
  [IUWP3_OWN_INCR_PREM] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP3_OWN_INCR_PREM] end,
  [IUWP3_RT_U] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP3_RT_U] end,
  [IUWP3_RT_S] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP3_RT_S] end,
  [IUWP3_LOAD_U] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP3_LOAD_U] end,
  [IUWP3_LOAD_S] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP3_LOAD_S] end,
  [IUWP3_AMT_U] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP3_AMT_U] end,
  [IUWP3_AMT_S] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP3_AMT_S] end,
  [IUWP3_RT_TXT] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP3_RT_TXT] end,
  [IUWP3_BASIS] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP3_BASIS] end,
  [IUWP3_PRM_UNEXP] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP3_PRM_UNEXP] end,
  [IUWP3_RT_TYPE] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP3_RT_TYPE] end,
  [IUWP3_NEW_PREM_U] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP3_NEW_PREM_U] end,
  [IUWP3_NEW_PREM_S] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP3_NEW_PREM_S] end,
  [IUWP3_RECALC_FLG] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP3_RECALC_FLG] end,
  [IUWP3_OVR_FLG] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP3_OVR_FLG] end,
  [IUWP3_DEDUCTIBLE_TYPE] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP3_DEDUCTIBLE_TYPE] end,
  [IUWP3_DEDUCTIBLE_AMT] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP3_DEDUCTIBLE_AMT] end,
  [IUWP3_REASON] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP3_REASON] end,
  [IUWP3_CAT] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP3_CAT] end,
  [IUWP3_SUBCAT] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP3_SUBCAT] end,
  [IUWP3_DRCR_IND] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP3_DRCR_IND] end,
  [IUWP3_NM_CD] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP3_NM_CD] end,
  [IUWP3_FINAL_RT_U] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP3_FINAL_RT_U] end,
  [IUWP3_FINAL_RT_S] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP3_FINAL_RT_S] end,
  [IUWP3_COVG_LOAD_S] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP3_COVG_LOAD_S] end,
  [IUWP3_FIRST_TIME] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP3_FIRST_TIME] end,
  [IUWP3_IN_EX_IND] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP3_IN_EX_IND] end,
  [IUWP3_OWN_NEW_PREM_U] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP3_OWN_NEW_PREM_U] end,
  [IUWP3_OWN_NEW_PREM_S] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP3_OWN_NEW_PREM_S] end,
  [IUWP3_CATAST_ZONE] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP3_CATAST_ZONE] end,
  [IUWP3_LIMIT] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP3_LIMIT] end,
  [IUWP3_UNLIMIT_SI] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP3_UNLIMIT_SI] end,
  [IUWP3_DED_CODE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP3_DED_CODE] end,
  [IUWP3_OLD_ANNUAL_PRM] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP3_OLD_ANNUAL_PRM] end,
  [IUWP3_OWN_OLD_ANNUAL_PRM] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP3_OWN_OLD_ANNUAL_PRM] end,
  [IUWP3_OLD_MODAL_PRM] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP3_OLD_MODAL_PRM] end,
  [IUWP3_OWN_OLD_MODAL_PRM] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP3_OWN_OLD_MODAL_PRM] end,
  [IUWP3_NEW_MODAL_PRM] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP3_NEW_MODAL_PRM] end,
  [IUWP3_OWN_NEW_MODAL_PRM] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP3_OWN_NEW_MODAL_PRM] end,
  [IUWP3_RATE_VERS_FLG] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP3_RATE_VERS_FLG] end,
  [IUWP3_LAST_LOAD_REC] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP3_LAST_LOAD_REC] end,
  [IUWP3_UNIT] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP3_UNIT] end,
  [IUWP3_SI_TP] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP3_SI_TP] end,
  [IUWP3_AGREE_VAL] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP3_AGREE_VAL] end,
  [IUWP3_SELF_INS_PERC] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP3_SELF_INS_PERC] end,
  [IUWP3_LOAD_FLG] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP3_LOAD_FLG] end,
  [IUWP3_IDV_FLG] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP3_IDV_FLG] end,
  [IUWP3_PREM_CURR] = case substring(@bitmap,8,1) & 4 when 4 then @c59 else [IUWP3_PREM_CURR] end,
  [IUWP3_PREM_CURR_RATE] = case substring(@bitmap,8,1) & 8 when 8 then @c60 else [IUWP3_PREM_CURR_RATE] end,
  [IUWP3_SI_CURR] = case substring(@bitmap,8,1) & 16 when 16 then @c61 else [IUWP3_SI_CURR] end,
  [IUWP3_SI_CURR_RATE] = case substring(@bitmap,8,1) & 32 when 32 then @c62 else [IUWP3_SI_CURR_RATE] end,
  [IUWP3_OLD_CUM_SI_BASE] = case substring(@bitmap,8,1) & 64 when 64 then @c63 else [IUWP3_OLD_CUM_SI_BASE] end,
  [IUWP3_INCR_SI_BASE] = case substring(@bitmap,8,1) & 128 when 128 then @c64 else [IUWP3_INCR_SI_BASE] end,
  [IUWP3_OWN_INCR_SI_BASE] = case substring(@bitmap,9,1) & 1 when 1 then @c65 else [IUWP3_OWN_INCR_SI_BASE] end,
  [IUWP3_OLD_CUM_PREM_BASE] = case substring(@bitmap,9,1) & 2 when 2 then @c66 else [IUWP3_OLD_CUM_PREM_BASE] end,
  [IUWP3_INCR_PREM_BASE] = case substring(@bitmap,9,1) & 4 when 4 then @c67 else [IUWP3_INCR_PREM_BASE] end,
  [IUWP3_OWN_INCR_PREM_BASE] = case substring(@bitmap,9,1) & 8 when 8 then @c68 else [IUWP3_OWN_INCR_PREM_BASE] end,
  [IUWP3_NEW_PREM_U_BASE] = case substring(@bitmap,9,1) & 16 when 16 then @c69 else [IUWP3_NEW_PREM_U_BASE] end,
  [IUWP3_NEW_PREM_S_BASE] = case substring(@bitmap,9,1) & 32 when 32 then @c70 else [IUWP3_NEW_PREM_S_BASE] end,
  [IUWP3_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,9,1) & 64 when 64 then @c71 else [IUWP3_OLD_ANNUAL_PRM_BASE] end,
  [IUWP3_OWN_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,9,1) & 128 when 128 then @c72 else [IUWP3_OWN_OLD_ANNUAL_PRM_BASE] end,
  [IUWP3_OLD_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 1 when 1 then @c73 else [IUWP3_OLD_MODAL_PRM_BASE] end,
  [IUWP3_OWN_OLD_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 2 when 2 then @c74 else [IUWP3_OWN_OLD_MODAL_PRM_BASE] end,
  [IUWP3_NEW_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 4 when 4 then @c75 else [IUWP3_NEW_MODAL_PRM_BASE] end,
  [IUWP3_OWN_NEW_MODAL_PRM_BASE] = case substring(@bitmap,10,1) & 8 when 8 then @c76 else [IUWP3_OWN_NEW_MODAL_PRM_BASE] end,
  [IUWP3_PRM_UNEXP_BASE] = case substring(@bitmap,10,1) & 16 when 16 then @c77 else [IUWP3_PRM_UNEXP_BASE] end,
  [IUWP3_AMT_U_BASE] = case substring(@bitmap,10,1) & 32 when 32 then @c78 else [IUWP3_AMT_U_BASE] end,
  [IUWP3_AMT_S_BASE] = case substring(@bitmap,10,1) & 64 when 64 then @c79 else [IUWP3_AMT_S_BASE] end,
  [IUWP3_AGREE_VAL_BASE] = case substring(@bitmap,10,1) & 128 when 128 then @c80 else [IUWP3_AGREE_VAL_BASE] end,
  [IUWP3_EFF_DATE] = case substring(@bitmap,11,1) & 1 when 1 then @c81 else [IUWP3_EFF_DATE] end,
  [IUWP3_EXCESS_CODE] = case substring(@bitmap,11,1) & 2 when 2 then @c82 else [IUWP3_EXCESS_CODE] end,
  [IUWP3_EXCESS_AMT] = case substring(@bitmap,11,1) & 4 when 4 then @c83 else [IUWP3_EXCESS_AMT] end,
  [IUWFGH_PLN_CD] = case substring(@bitmap,11,1) & 8 when 8 then @c84 else [IUWFGH_PLN_CD] end,
  [IUWFGH_COB_CD] = case substring(@bitmap,11,1) & 16 when 16 then @c85 else [IUWFGH_COB_CD] end,
  [IUWFGH_BENF_LMT1] = case substring(@bitmap,11,1) & 32 when 32 then @c86 else [IUWFGH_BENF_LMT1] end,
  [IUWFGH_BENF_LMT1_TYPE] = case substring(@bitmap,11,1) & 64 when 64 then @c87 else [IUWFGH_BENF_LMT1_TYPE] end,
  [IUWFGH_BENF_LMT2] = case substring(@bitmap,11,1) & 128 when 128 then @c88 else [IUWFGH_BENF_LMT2] end,
  [IUWFGH_BENF_LMT2_TYPE] = case substring(@bitmap,12,1) & 1 when 1 then @c89 else [IUWFGH_BENF_LMT2_TYPE] end,
  [IUWFGH_CO_PYMT] = case substring(@bitmap,12,1) & 2 when 2 then @c90 else [IUWFGH_CO_PYMT] end,
  [IUWFGH_DEDUCTIBLES] = case substring(@bitmap,12,1) & 4 when 4 then @c91 else [IUWFGH_DEDUCTIBLES] end   where [IUWP3_POL_NO] = @pkc1
  and [IUWP3_POL_ENDT_NO] = @pkc2
  and [IUWP3_ITEM_NO] = @pkc3
  and [IUWP3_SECT_NO] = @pkc4
  and [IUWP3_COVG_CD] = @pkc5
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP3_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_ITEM_NO] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_SECT_NO] = ' + convert(nvarchar(100),@pkc4,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP3_COVG_CD] = ' + convert(nvarchar(100),@pkc5,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL3]', @param2=@primarykey_text   End
end 
end 
