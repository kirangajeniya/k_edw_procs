-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL1H

create procedure [sp_MSins_dboIUMPL1H]
    @c1 varchar(16),
    @c2 varchar(5),
    @c3 varchar(3),
    @c4 numeric(2,0),
    @c5 varchar(2),
    @c6 varchar(2),
    @c7 varchar(1),
    @c8 varchar(2),
    @c9 varchar(2),
    @c10 varchar(4),
    @c11 varchar(4),
    @c12 varchar(12),
    @c13 varchar(12),
    @c14 varchar(12),
    @c15 varchar(12),
    @c16 varchar(12),
    @c17 varchar(12),
    @c18 varchar(4),
    @c19 numeric(6,0),
    @c20 numeric(6,0),
    @c21 varchar(1),
    @c22 varchar(1),
    @c23 varchar(2),
    @c24 varchar(2),
    @c25 varchar(4),
    @c26 varchar(4),
    @c27 varchar(1),
    @c28 varchar(20),
    @c29 numeric(1,0),
    @c30 numeric(1,0),
    @c31 varchar(1),
    @c32 varchar(1),
    @c33 varchar(1),
    @c34 varchar(4),
    @c35 varchar(10),
    @c36 varchar(10),
    @c37 varchar(6),
    @c38 varchar(1),
    @c39 numeric(10,0),
    @c40 numeric(6,0),
    @c41 varchar(30)
as
begin  
 insert into [FGEN_SG].[IUMPL1H] (
  [IUWP1_POL_NO],
  [IUWP1_LAST_ITEM_NO],
  [IUWP1_LAST_POL_ENDT_NO],
  [IUWP1_MAX_SECT_NO],
  [IUWP1_POL_ST],
  [IUWP1_RENEWAL_ST],
  [IUWP1_CATG_CD],
  [IUWP1_BR_CD],
  [IUWP1_INCP_BR_CD],
  [IUWP1_PRD_CD],
  [IUWP1_INCP_PRD_CD],
  [IUWP1_ACC_CD],
  [IUWP1_INCP_ACC_CD],
  [IUWP1_CLI_CD],
  [IUWP1_INCP_CLI_CD],
  [IUWP1_ORACC_CD],
  [IUWP1_INCP_ORACC_CD],
  [IUWP1_UWYR],
  [IUWP1_ICP_DT],
  [IUWP1_EXP_DT],
  [IUWP1_RI_MTHD],
  [IUWP1_RI_LVL],
  [IUWP1_RENEW_MTHD],
  [IUWP1_RN_CD],
  [IUWP1_SI_CUR],
  [IUWP1_PRM_CUR],
  [IUWP1_POL_CREF_TYPE],
  [IUWP1_POL_CREF_NO],
  [IUWP1_POL_NO_CLAIM],
  [IUWP1_POL_NO_ENDT],
  [IUWP1_COINS_PREM100X],
  [IUWP1_COINS_CLAIM100X],
  [IUWP1_ALT_NO_FLG],
  [IUWP1_REASON],
  [ZS_TDAV1],
  [ZS_TDAV2],
  [IUWP1_COLL_STOP],
  [IUWP1_MANDT_SERV],
  [IUWP1_MANDT_SYN],
  [IUWP1_TOT_CLM],
  [IUWP1_LAST_OPR_ID]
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
  @c41 ) 
end  
