-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAXMPROD

create procedure [sp_MSins_dboIAXMPROD]
    @c1 varchar(4),
    @c2 varchar(256),
    @c3 varchar(4),
    @c4 varchar(1),
    @c5 varchar(1),
    @c6 varchar(4),
    @c7 varchar(1),
    @c8 varchar(1),
    @c9 varchar(30),
    @c10 varchar(8),
    @c11 varchar(8),
    @c12 numeric(6,0),
    @c13 numeric(6,0),
    @c14 varchar(1),
    @c15 varchar(3),
    @c16 varchar(8),
    @c17 varchar(8),
    @c18 numeric(6,0),
    @c19 numeric(6,0),
    @c20 varchar(1),
    @c21 varchar(3),
    @c22 varchar(8),
    @c23 varchar(8),
    @c24 numeric(6,0),
    @c25 numeric(6,0),
    @c26 varchar(1),
    @c27 numeric(12,0),
    @c28 numeric(6,0),
    @c29 numeric(6,0),
    @c30 varchar(1),
    @c31 varchar(8),
    @c32 varchar(8),
    @c33 varchar(1),
    @c34 varchar(1),
    @c35 varchar(1),
    @c36 varchar(1),
    @c37 varchar(1),
    @c38 varchar(6),
    @c39 varchar(2),
    @c40 varchar(1),
    @c41 varchar(1),
    @c42 numeric(4,2),
    @c43 numeric(2,0),
    @c44 varchar(1),
    @c45 numeric(4,2),
    @c46 varchar(1),
    @c47 varchar(1),
    @c48 varchar(1),
    @c49 varchar(10),
    @c50 varchar(4),
    @c51 varchar(4),
    @c52 varchar(8),
    @c53 varchar(30),
    @c54 varchar(30),
    @c55 varchar(30),
    @c56 varchar(1),
    @c57 numeric(4,2),
    @c58 varchar(1),
    @c59 varchar(1),
    @c60 varchar(1),
    @c61 varchar(5),
    @c62 varchar(2000),
    @c63 varchar(2000),
    @c64 varchar(256),
    @c65 char(1),
    @c66 varchar(25),
    @c67 numeric(6,0),
    @c68 numeric(6,0),
    @c69 varchar(1),
    @c70 varchar(max)
as
begin  
 insert into [FGEN_SG].[IAXMPROD] (
  [IAXPD_CD],
  [IAXPD_DC],
  [IAXPD_TP],
  [IAXPD_ISS_DT],
  [IAXPD_ACC_DT],
  [IAXPD_CL_GP],
  [IAXPD_NO_EFF_DT_VAL],
  [IAXPD_CERT_POL_REN_IND],
  [IAXPD_ENT_ID],
  [IAXPD_ENT_TRM_ID],
  [IAXPD_ENT_FNC_ID],
  [IAXPD_ENT_DT],
  [IAXPD_ENT_TM],
  [IAXPD_ENT_MOD],
  [IAXPD_AUT_ID1],
  [IAXPD_AUT_TRM1],
  [IAXPD_AUT_FNC1],
  [IAXPD_AUT_DT1],
  [IAXPD_AUT_TM1],
  [IAXPD_AUT_MOD1],
  [IAXPD_AUT_ID2],
  [IAXPD_AUT_TRM2],
  [IAXPD_AUT_FNC2],
  [IAXPD_AUT_DT2],
  [IAXPD_AUT_TM2],
  [IAXPD_AUT_MOD2],
  [IAXPD_TRANS_ID],
  [IAXPD_EFF_DT],
  [IAXPD_EFF_TM],
  [IAXPD_BDI_FLG],
  [IAXPD_SHT_TERM_TABLE],
  [IAXPD_SHT_TERM_CAN_TABLE],
  [IAXPD_COVER_NOTE_FLG],
  [IAXPD_STAT_CLASS],
  [IAXPD_RN_CP_TEXT],
  [IAXPD_RN_ANNUAL_FLG],
  [IAXPD_RN_CV_EXT],
  [IAXPD_DOC_GP],
  [IAXPD_TERM],
  [IAXPD_RN_FLG],
  [IAXPD_EPI_METHOD],
  [IAXPD_FLAT_X],
  [IAXPD_NO_MTH],
  [IAXPD_DEDUCT_BASIS],
  [IAXPD_DEDUCT_X],
  [IAXPD_DED_FLAG],
  [IAXPD_TEXT_FLG],
  [IAXPD_GL_DT_FLG],
  [ZS_SDAV],
  [IAXPD_YTD_FLG],
  [IAXPD_MODE_RULE],
  [IAXPD_FORM_ID],
  [IAXPD_SINGLE_ITM_SCR],
  [IAXPD_MULTI_ITM_SCR],
  [IAXPD_GROUP_SCR],
  [IAXPD_RI_DEDUCT_BASIS],
  [IAXPD_RI_DEDUCT_X],
  [IAXPD_RI_DED_FLAG],
  [IAXPD_RI_YTD_FLG],
  [DEFUNCT],
  [HASALLOW],
  [PROD_LIST],
  [GRP_LIST],
  [IAXPD_DC2],
  [IAXPD_FGH_HEALTH_FLAG],
  [IAXPD_RATING_TYPE],
  [IAXPD_EXP_DT],
  [IAXPD_EXP_TM],
  [IAXPD_TRAVEL_FLAG],
  [IAXPD_JSON_STRING]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8,
  @c9,
  @c10,
  @c11,
  @c12,
  @c13,
  @c14,
  @c15,
  @c16,
  @c17,
  @c18,
  @c19,
  @c20,
  @c21,
  @c22,
  @c23,
  @c24,
  @c25,
  @c26,
  @c27,
  @c28,
  @c29,
  @c30,
  @c31,
  @c32,
  @c33,
  @c34,
  @c35,
  @c36,
  @c37,
  @c38,
  @c39,
  @c40,
  @c41,
  @c42,
  @c43,
  @c44,
  @c45,
  @c46,
  @c47,
  @c48,
  @c49,
  @c50,
  @c51,
  @c52,
  @c53,
  @c54,
  @c55,
  @c56,
  @c57,
  @c58,
  @c59,
  @c60,
  @c61,
  @c62,
  @c63,
  @c64,
  @c65,
  @c66,
  @c67,
  @c68,
  @c69,
  @c70 ) 
end  
