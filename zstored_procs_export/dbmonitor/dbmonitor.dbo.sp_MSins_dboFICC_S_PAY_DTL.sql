-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_S_PAY_DTL

create procedure [sp_MSins_dboFICC_S_PAY_DTL]
    @c1 varchar(16),
    @c2 varchar(20),
    @c3 varchar(12),
    @c4 varchar(8),
    @c5 varchar(4),
    @c6 numeric(5,0),
    @c7 varchar(1),
    @c8 varchar(1),
    @c9 numeric(21,6),
    @c10 numeric(21,6),
    @c11 numeric(21,6),
    @c12 numeric(21,6),
    @c13 numeric(21,6),
    @c14 numeric(21,6),
    @c15 numeric(21,6),
    @c16 numeric(21,6),
    @c17 numeric(21,6),
    @c18 numeric(21,6),
    @c19 numeric(21,6),
    @c20 numeric(21,6),
    @c21 numeric(21,6),
    @c22 numeric(21,6),
    @c23 numeric(21,6),
    @c24 numeric(21,6),
    @c25 varchar(1),
    @c26 varchar(255)
as
begin  
 insert into [FGEN_SG].[FICC_S_PAY_DTL] (
  [CLAIMNO],
  [PAYEE_TYPE],
  [PAYEE_CODE],
  [CLAIM_CODE],
  [CURRENCYCD],
  [SEQ_NO],
  [CLAIM_CODE_TP],
  [UNALLOC_AMT],
  [TRANS_AMT_BASE],
  [TRANS_AMT_CLAIM],
  [TRANS_AMT_PAY],
  [TRANS_AMT_PREMIUM],
  [OP_BAL_BASE],
  [OP_BAL_CLAIM],
  [OP_BAL_PAY],
  [OP_BAL_PREMIUM],
  [OUR_OP_BAL_BASE],
  [OUR_OP_BAL_CLAIM],
  [OUR_OP_BAL_PAY],
  [OUR_OP_BAL_PREMIUM],
  [OUR_TRANS_AMT_BASE],
  [OUR_TRANS_AMT_CLAIM],
  [OUR_TRANS_AMT_PAY],
  [OUR_TRANS_AMT_PREMIUM],
  [RECALCULATE],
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
  @c26 ) 
end  
