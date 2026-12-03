-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_M_CLAIMCODE

create procedure [sp_MSins_dboFICC_M_CLAIMCODE]
    @c1 varchar(16),
    @c2 varchar(6),
    @c3 numeric(21,6),
    @c4 numeric(21,6),
    @c5 numeric(21,6),
    @c6 numeric(21,6),
    @c7 numeric(21,6),
    @c8 numeric(21,6),
    @c9 numeric(21,6),
    @c10 numeric(21,6),
    @c11 numeric(21,6),
    @c12 numeric(21,6),
    @c13 numeric(21,6),
    @c14 numeric(21,6),
    @c15 varchar(6),
    @c16 varchar(4),
    @c17 varchar(4),
    @c18 varchar(1),
    @c19 varchar(4),
    @c20 numeric(21,6),
    @c21 numeric(14,6),
    @c22 numeric(5,0),
    @c23 numeric(21,6),
    @c24 numeric(21,6),
    @c25 numeric(21,6),
    @c26 numeric(21,6),
    @c27 varchar(1),
    @c28 numeric(21,6),
    @c29 numeric(21,6),
    @c30 numeric(21,6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 numeric(21,6),
    @c36 varchar(1),
    @c37 numeric(21,6),
    @c38 numeric(21,6),
    @c39 varchar(1),
    @c40 varchar(255)
as
begin  
 insert into [FGEN_SG].[FICC_M_CLAIMCODE] (
  [CLAIMNO],
  [CLAIM_CD],
  [CLAIM_OPEN_BAL_ORG],
  [CLAIM_TRANS_AMT_ORG],
  [CLAIM_OPEN_BAL_BASE],
  [CLAIM_TRANS_AMT_BASE],
  [CLAIM_OPEN_BAL_PRM],
  [CLAIM_TRANS_AMT_PRM],
  [CLAIM_OUR_OPEN_BAL_ORG],
  [CLAIM_OUR_TRANS_AMT_ORG],
  [CLAIM_OUR_OPEN_BAL_BASE],
  [CLAIM_OUR_TRANS_AMT_BASE],
  [CLAIM_OUR_OPEN_BAL_PRM],
  [CLAIM_OUR_TRANS_AMT_PRM],
  [PRM_CD],
  [CLAIM_CUR],
  [CATAST_ZONE],
  [CLAIM_CD_TYPE],
  [MVMTNO],
  [CLAIM_CLOSE_AMT_ORG],
  [RATE],
  [CLAIM_SEQ],
  [CLAIM_OPEN_BAL_CCC],
  [CLAIM_TRANS_AMT_CCC],
  [CLAIM_OUR_OPEN_BAL_CCC],
  [CLAIM_OUR_TRANS_AMT_CCC],
  [RECALCULATEFLAG],
  [CLAIM_CLOSE_AMT_PAY],
  [CLAIM_CLOSE_AMT_BASE],
  [CLAIM_CLOSE_AMT_CCC],
  [CLAIM_CLOSE_AMT_PRM],
  [CLAIM_TRANS_AMT_PAY],
  [CLAIM_OUR_TRANS_AMT_PAY],
  [CLAIM_OUR_OPEN_BAL_PAY],
  [CLAIM_OPEN_BAL_PAY],
  [PREVIOUSMVMT],
  [RESERVEAMT],
  [DEDUCTIBLEAMT],
  [OWNDAMAGEFLAG],
  [REMARKS]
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
  @c40 ) 
end  
