-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSupd_dboIUMPL4P

create procedure [sp_MSupd_dboIUMPL4P]
  @c1 varchar(16) = NULL,
  @c2 varchar(3) = NULL,
  @c3 varchar(6) = NULL,
  @c4 numeric(2,0) = NULL,
  @c5 numeric(21,6) = NULL,
  @c6 numeric(21,6) = NULL,
  @c7 numeric(21,6) = NULL,
  @c8 numeric(21,6) = NULL,
  @c9 varchar(2) = NULL,
  @c10 float = NULL,
  @c11 numeric(12,8) = NULL,
  @c12 varchar(20) = NULL,
  @c13 varchar(2) = NULL,
  @c14 varchar(2) = NULL,
  @c15 varchar(1) = NULL,
  @c16 varchar(1) = NULL,
  @c17 varchar(4) = NULL,
  @c18 numeric(12,6) = NULL,
  @c19 varchar(1) = NULL,
  @c20 varchar(12) = NULL,
  @c21 varchar(1) = NULL,
  @c22 varchar(1) = NULL,
  @c23 numeric(21,6) = NULL,
  @c24 numeric(21,6) = NULL,
  @c25 numeric(21,6) = NULL,
  @c26 numeric(21,6) = NULL,
  @c27 numeric(21,6) = NULL,
  @c28 numeric(21,6) = NULL,
  @c29 numeric(21,6) = NULL,
  @c30 numeric(21,6) = NULL,
  @c31 numeric(21,6) = NULL,
  @c32 numeric(21,6) = NULL,
  @c33 numeric(21,6) = NULL,
  @c34 numeric(21,6) = NULL,
  @c35 varchar(1) = NULL,
  @c36 numeric(12,8) = NULL,
  @c37 numeric(12,8) = NULL,
  @c38 numeric(12,8) = NULL,
  @c39 varchar(4) = NULL,
  @c40 numeric(12,6) = NULL,
  @c41 varchar(4) = NULL,
  @c42 numeric(12,6) = NULL,
  @c43 numeric(21,6) = NULL,
  @c44 numeric(21,6) = NULL,
  @c45 numeric(21,6) = NULL,
  @c46 numeric(21,6) = NULL,
  @c47 numeric(21,6) = NULL,
  @c48 numeric(21,6) = NULL,
  @c49 numeric(21,6) = NULL,
  @c50 numeric(21,6) = NULL,
  @c51 numeric(21,6) = NULL,
  @c52 numeric(21,6) = NULL,
  @c53 numeric(21,6) = NULL,
  @c54 numeric(21,6) = NULL,
  @c55 numeric(21,6) = NULL,
  @c56 numeric(21,6) = NULL,
  @c57 numeric(21,6) = NULL,
  @c58 numeric(21,6) = NULL,
  @pkc1 varchar(16) = NULL,
  @pkc2 varchar(3) = NULL,
  @pkc3 varchar(6) = NULL,
  @pkc4 varchar(4) = NULL,
  @bitmap binary(8)  as  begin  
 declare @primarykey_text nvarchar(100) = ''
if (substring(@bitmap,1,1) & 1 = 1) or   (substring(@bitmap,1,1) & 2 = 2) or   (substring(@bitmap,1,1) & 4 = 4) or   (substring(@bitmap,5,1) & 64 = 64)  begin 
update [FGEN_SG].[IUMPL4P] set
  [IUWP4_POL_NO] = case substring(@bitmap,1,1) & 1 when 1 then @c1 else [IUWP4_POL_NO] end,
  [IUWP4_POL_ENDT_NO] = case substring(@bitmap,1,1) & 2 when 2 then @c2 else [IUWP4_POL_ENDT_NO] end,
  [IUWP4_COVG_CD] = case substring(@bitmap,1,1) & 4 when 4 then @c3 else [IUWP4_COVG_CD] end,
  [IUWP4_COVG_SEQ] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP4_COVG_SEQ] end,
  [IUWP4_OLD_CUM_PREM] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP4_OLD_CUM_PREM] end,
  [IUWP4_NEW_INCR_PREM] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP4_NEW_INCR_PREM] end,
  [IUWP4_OWN_NEW_INCR_PREM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP4_OWN_NEW_INCR_PREM] end,
  [IUWP4_BASIS_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP4_BASIS_AMT] end,
  [IUWP4_RT_TYPE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP4_RT_TYPE] end,
  [IUWP4_RT_U] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP4_RT_U] end,
  [IUWP4_RT_S] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP4_RT_S] end,
  [IUWP4_RT_TXT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP4_RT_TXT] end,
  [IUWP4_COVG_CAT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP4_COVG_CAT] end,
  [IUWP4_COVG_SUBCAT] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP4_COVG_SUBCAT] end,
  [IUWP4_COVG_DRCR_IND] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP4_COVG_DRCR_IND] end,
  [IUWP4_COVG_OVR_FLG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP4_COVG_OVR_FLG] end,
  [IUWP4_COVG_CUR_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP4_COVG_CUR_CD] end,
  [IUWP4_COVG_CUR_HM_RT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP4_COVG_CUR_HM_RT] end,
  [IUWP4_COVG_RECALC_FLG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP4_COVG_RECALC_FLG] end,
  [IUWP4_NM_CD] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP4_NM_CD] end,
  [IUWP4_FIRST_TIME] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP4_FIRST_TIME] end,
  [IUWP4_IN_EX_IND] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP4_IN_EX_IND] end,
  [IUWP4_AMT_U] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP4_AMT_U] end,
  [IUWP4_AMT_S] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP4_AMT_S] end,
  [IUWP4_OLD_ANNUAL_PRM] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP4_OLD_ANNUAL_PRM] end,
  [IUWP4_OWN_OLD_ANNUAL_PRM] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP4_OWN_OLD_ANNUAL_PRM] end,
  [IUWP4_NEW_ANNUAL_PRM] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP4_NEW_ANNUAL_PRM] end,
  [IUWP4_OWN_NEW_ANNUAL_PRM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP4_OWN_NEW_ANNUAL_PRM] end,
  [IUWP4_NEW_PRORATA_PRM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP4_NEW_PRORATA_PRM] end,
  [IUWP4_OWN_NEW_PRORATA_PRM] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP4_OWN_NEW_PRORATA_PRM] end,
  [IUWP4_OLD_MODAL_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP4_OLD_MODAL_PRM] end,
  [IUWP4_OWN_OLD_MODAL_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP4_OWN_OLD_MODAL_PRM] end,
  [IUWP4_NEW_MODAL_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP4_NEW_MODAL_PRM] end,
  [IUWP4_OWN_NEW_MODAL_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP4_OWN_NEW_MODAL_PRM] end,
  [IUWP4_RATE_VERS_FLG] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP4_RATE_VERS_FLG] end,
  [IUWP4_PRORATA_FULL] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP4_PRORATA_FULL] end,
  [IUWP4_PRORATA_EXP] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP4_PRORATA_EXP] end,
  [IUWP4_PRORATA_UNEXP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP4_PRORATA_UNEXP] end,
  [IUWP4_PREM_CURR] = case substring(@bitmap,5,1) & 64 when 64 then @c39 else [IUWP4_PREM_CURR] end,
  [IUWP4_PREM_CURR_RATE] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP4_PREM_CURR_RATE] end,
  [IUWP4_SI_CURR] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP4_SI_CURR] end,
  [IUWP4_SI_CURR_RATE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP4_SI_CURR_RATE] end,
  [IUWP4_OLD_CUM_PREM_BASE] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP4_OLD_CUM_PREM_BASE] end,
  [IUWP4_NEW_INCR_PREM_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP4_NEW_INCR_PREM_BASE] end,
  [IUWP4_OWN_NEW_INCR_PREM_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP4_OWN_NEW_INCR_PREM_BASE] end,
  [IUWP4_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP4_OLD_ANNUAL_PRM_BASE] end,
  [IUWP4_OWN_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP4_OWN_OLD_ANNUAL_PRM_BASE] end,
  [IUWP4_NEW_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP4_NEW_ANNUAL_PRM_BASE] end,
  [IUWP4_OWN_NEW_ANNUAL_PRM_BASE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP4_OWN_NEW_ANNUAL_PRM_BASE] end,
  [IUWP4_NEW_PRORATA_PRM_BASE] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP4_NEW_PRORATA_PRM_BASE] end,
  [IUWP4_OWN_NEW_PRORATA_PRM_BASE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP4_OWN_NEW_PRORATA_PRM_BASE] end,
  [IUWP4_OLD_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP4_OLD_MODAL_PRM_BASE] end,
  [IUWP4_OWN_OLD_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP4_OWN_OLD_MODAL_PRM_BASE] end,
  [IUWP4_NEW_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP4_NEW_MODAL_PRM_BASE] end,
  [IUWP4_OWN_NEW_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP4_OWN_NEW_MODAL_PRM_BASE] end,
  [IUWP4_BASIS_AMT_BASE] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP4_BASIS_AMT_BASE] end,
  [IUWP4_AMT_U_BASE] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP4_AMT_U_BASE] end,
  [IUWP4_AMT_S_BASE] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP4_AMT_S_BASE] end   where [IUWP4_POL_NO] = @pkc1
  and [IUWP4_POL_ENDT_NO] = @pkc2
  and [IUWP4_COVG_CD] = @pkc3
  and [IUWP4_PREM_CURR] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP4_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_PREM_CURR] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL4P]', @param2=@primarykey_text   End
end  
else  begin 
update [FGEN_SG].[IUMPL4P] set
  [IUWP4_COVG_SEQ] = case substring(@bitmap,1,1) & 8 when 8 then @c4 else [IUWP4_COVG_SEQ] end,
  [IUWP4_OLD_CUM_PREM] = case substring(@bitmap,1,1) & 16 when 16 then @c5 else [IUWP4_OLD_CUM_PREM] end,
  [IUWP4_NEW_INCR_PREM] = case substring(@bitmap,1,1) & 32 when 32 then @c6 else [IUWP4_NEW_INCR_PREM] end,
  [IUWP4_OWN_NEW_INCR_PREM] = case substring(@bitmap,1,1) & 64 when 64 then @c7 else [IUWP4_OWN_NEW_INCR_PREM] end,
  [IUWP4_BASIS_AMT] = case substring(@bitmap,1,1) & 128 when 128 then @c8 else [IUWP4_BASIS_AMT] end,
  [IUWP4_RT_TYPE] = case substring(@bitmap,2,1) & 1 when 1 then @c9 else [IUWP4_RT_TYPE] end,
  [IUWP4_RT_U] = case substring(@bitmap,2,1) & 2 when 2 then @c10 else [IUWP4_RT_U] end,
  [IUWP4_RT_S] = case substring(@bitmap,2,1) & 4 when 4 then @c11 else [IUWP4_RT_S] end,
  [IUWP4_RT_TXT] = case substring(@bitmap,2,1) & 8 when 8 then @c12 else [IUWP4_RT_TXT] end,
  [IUWP4_COVG_CAT] = case substring(@bitmap,2,1) & 16 when 16 then @c13 else [IUWP4_COVG_CAT] end,
  [IUWP4_COVG_SUBCAT] = case substring(@bitmap,2,1) & 32 when 32 then @c14 else [IUWP4_COVG_SUBCAT] end,
  [IUWP4_COVG_DRCR_IND] = case substring(@bitmap,2,1) & 64 when 64 then @c15 else [IUWP4_COVG_DRCR_IND] end,
  [IUWP4_COVG_OVR_FLG] = case substring(@bitmap,2,1) & 128 when 128 then @c16 else [IUWP4_COVG_OVR_FLG] end,
  [IUWP4_COVG_CUR_CD] = case substring(@bitmap,3,1) & 1 when 1 then @c17 else [IUWP4_COVG_CUR_CD] end,
  [IUWP4_COVG_CUR_HM_RT] = case substring(@bitmap,3,1) & 2 when 2 then @c18 else [IUWP4_COVG_CUR_HM_RT] end,
  [IUWP4_COVG_RECALC_FLG] = case substring(@bitmap,3,1) & 4 when 4 then @c19 else [IUWP4_COVG_RECALC_FLG] end,
  [IUWP4_NM_CD] = case substring(@bitmap,3,1) & 8 when 8 then @c20 else [IUWP4_NM_CD] end,
  [IUWP4_FIRST_TIME] = case substring(@bitmap,3,1) & 16 when 16 then @c21 else [IUWP4_FIRST_TIME] end,
  [IUWP4_IN_EX_IND] = case substring(@bitmap,3,1) & 32 when 32 then @c22 else [IUWP4_IN_EX_IND] end,
  [IUWP4_AMT_U] = case substring(@bitmap,3,1) & 64 when 64 then @c23 else [IUWP4_AMT_U] end,
  [IUWP4_AMT_S] = case substring(@bitmap,3,1) & 128 when 128 then @c24 else [IUWP4_AMT_S] end,
  [IUWP4_OLD_ANNUAL_PRM] = case substring(@bitmap,4,1) & 1 when 1 then @c25 else [IUWP4_OLD_ANNUAL_PRM] end,
  [IUWP4_OWN_OLD_ANNUAL_PRM] = case substring(@bitmap,4,1) & 2 when 2 then @c26 else [IUWP4_OWN_OLD_ANNUAL_PRM] end,
  [IUWP4_NEW_ANNUAL_PRM] = case substring(@bitmap,4,1) & 4 when 4 then @c27 else [IUWP4_NEW_ANNUAL_PRM] end,
  [IUWP4_OWN_NEW_ANNUAL_PRM] = case substring(@bitmap,4,1) & 8 when 8 then @c28 else [IUWP4_OWN_NEW_ANNUAL_PRM] end,
  [IUWP4_NEW_PRORATA_PRM] = case substring(@bitmap,4,1) & 16 when 16 then @c29 else [IUWP4_NEW_PRORATA_PRM] end,
  [IUWP4_OWN_NEW_PRORATA_PRM] = case substring(@bitmap,4,1) & 32 when 32 then @c30 else [IUWP4_OWN_NEW_PRORATA_PRM] end,
  [IUWP4_OLD_MODAL_PRM] = case substring(@bitmap,4,1) & 64 when 64 then @c31 else [IUWP4_OLD_MODAL_PRM] end,
  [IUWP4_OWN_OLD_MODAL_PRM] = case substring(@bitmap,4,1) & 128 when 128 then @c32 else [IUWP4_OWN_OLD_MODAL_PRM] end,
  [IUWP4_NEW_MODAL_PRM] = case substring(@bitmap,5,1) & 1 when 1 then @c33 else [IUWP4_NEW_MODAL_PRM] end,
  [IUWP4_OWN_NEW_MODAL_PRM] = case substring(@bitmap,5,1) & 2 when 2 then @c34 else [IUWP4_OWN_NEW_MODAL_PRM] end,
  [IUWP4_RATE_VERS_FLG] = case substring(@bitmap,5,1) & 4 when 4 then @c35 else [IUWP4_RATE_VERS_FLG] end,
  [IUWP4_PRORATA_FULL] = case substring(@bitmap,5,1) & 8 when 8 then @c36 else [IUWP4_PRORATA_FULL] end,
  [IUWP4_PRORATA_EXP] = case substring(@bitmap,5,1) & 16 when 16 then @c37 else [IUWP4_PRORATA_EXP] end,
  [IUWP4_PRORATA_UNEXP] = case substring(@bitmap,5,1) & 32 when 32 then @c38 else [IUWP4_PRORATA_UNEXP] end,
  [IUWP4_PREM_CURR_RATE] = case substring(@bitmap,5,1) & 128 when 128 then @c40 else [IUWP4_PREM_CURR_RATE] end,
  [IUWP4_SI_CURR] = case substring(@bitmap,6,1) & 1 when 1 then @c41 else [IUWP4_SI_CURR] end,
  [IUWP4_SI_CURR_RATE] = case substring(@bitmap,6,1) & 2 when 2 then @c42 else [IUWP4_SI_CURR_RATE] end,
  [IUWP4_OLD_CUM_PREM_BASE] = case substring(@bitmap,6,1) & 4 when 4 then @c43 else [IUWP4_OLD_CUM_PREM_BASE] end,
  [IUWP4_NEW_INCR_PREM_BASE] = case substring(@bitmap,6,1) & 8 when 8 then @c44 else [IUWP4_NEW_INCR_PREM_BASE] end,
  [IUWP4_OWN_NEW_INCR_PREM_BASE] = case substring(@bitmap,6,1) & 16 when 16 then @c45 else [IUWP4_OWN_NEW_INCR_PREM_BASE] end,
  [IUWP4_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 32 when 32 then @c46 else [IUWP4_OLD_ANNUAL_PRM_BASE] end,
  [IUWP4_OWN_OLD_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 64 when 64 then @c47 else [IUWP4_OWN_OLD_ANNUAL_PRM_BASE] end,
  [IUWP4_NEW_ANNUAL_PRM_BASE] = case substring(@bitmap,6,1) & 128 when 128 then @c48 else [IUWP4_NEW_ANNUAL_PRM_BASE] end,
  [IUWP4_OWN_NEW_ANNUAL_PRM_BASE] = case substring(@bitmap,7,1) & 1 when 1 then @c49 else [IUWP4_OWN_NEW_ANNUAL_PRM_BASE] end,
  [IUWP4_NEW_PRORATA_PRM_BASE] = case substring(@bitmap,7,1) & 2 when 2 then @c50 else [IUWP4_NEW_PRORATA_PRM_BASE] end,
  [IUWP4_OWN_NEW_PRORATA_PRM_BASE] = case substring(@bitmap,7,1) & 4 when 4 then @c51 else [IUWP4_OWN_NEW_PRORATA_PRM_BASE] end,
  [IUWP4_OLD_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 8 when 8 then @c52 else [IUWP4_OLD_MODAL_PRM_BASE] end,
  [IUWP4_OWN_OLD_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 16 when 16 then @c53 else [IUWP4_OWN_OLD_MODAL_PRM_BASE] end,
  [IUWP4_NEW_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 32 when 32 then @c54 else [IUWP4_NEW_MODAL_PRM_BASE] end,
  [IUWP4_OWN_NEW_MODAL_PRM_BASE] = case substring(@bitmap,7,1) & 64 when 64 then @c55 else [IUWP4_OWN_NEW_MODAL_PRM_BASE] end,
  [IUWP4_BASIS_AMT_BASE] = case substring(@bitmap,7,1) & 128 when 128 then @c56 else [IUWP4_BASIS_AMT_BASE] end,
  [IUWP4_AMT_U_BASE] = case substring(@bitmap,8,1) & 1 when 1 then @c57 else [IUWP4_AMT_U_BASE] end,
  [IUWP4_AMT_S_BASE] = case substring(@bitmap,8,1) & 2 when 2 then @c58 else [IUWP4_AMT_S_BASE] end   where [IUWP4_POL_NO] = @pkc1
  and [IUWP4_POL_ENDT_NO] = @pkc2
  and [IUWP4_COVG_CD] = @pkc3
  and [IUWP4_PREM_CURR] = @pkc4
if @@rowcount = 0      if @@microsoftversion>0x07320000    Begin          set @primarykey_text = @primarykey_text + '[IUWP4_POL_NO] = ' + convert(nvarchar(100),@pkc1,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_POL_ENDT_NO] = ' + convert(nvarchar(100),@pkc2,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_COVG_CD] = ' + convert(nvarchar(100),@pkc3,1) + ', '     set @primarykey_text = @primarykey_text + '[IUWP4_PREM_CURR] = ' + convert(nvarchar(100),@pkc4,1)     exec sp_MSreplraiserror @errorid=20598, @param1=N'[FGEN_SG].[IUMPL4P]', @param2=@primarykey_text   End
end 
end 
