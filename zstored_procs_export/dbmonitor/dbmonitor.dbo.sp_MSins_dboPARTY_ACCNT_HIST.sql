-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboPARTY_ACCNT_HIST

create procedure [sp_MSins_dboPARTY_ACCNT_HIST]
    @c1 varchar(12),
    @c2 numeric(4,0),
    @c3 varchar(40),
    @c4 varchar(25),
    @c5 varchar(10),
    @c6 varchar(40),
    @c7 varchar(40),
    @c8 varchar(1),
    @c9 varchar(25),
    @c10 varchar(255),
    @c11 varchar(12),
    @c12 varchar(40),
    @c13 varchar(40),
    @c14 varchar(16),
    @c15 varchar(255),
    @c16 varchar(10),
    @c17 varchar(10),
    @c18 varchar(10),
    @c19 varchar(12),
    @c20 numeric(21,6),
    @c21 char(1),
    @c22 char(1),
    @c23 varchar(30),
    @c24 varchar(30),
    @c25 varchar(30),
    @c26 numeric(18,0),
    @c27 datetime2(0)
as
begin  
 insert into [FGEN_SG].[PARTY_ACCNT_HIST] (
  [PARTYID],
  [SCN],
  [AC_NUMBER],
  [AGRMT_NUMBER],
  [CHQ_TYPE],
  [DRW_BANK],
  [DRW_BRANCH],
  [HOLD_FLAG],
  [MAX_CREDIT_PERIOD],
  [NFO_ACTION],
  [PARTY_FOR_PAYMENT],
  [STMT_ACC_FORMAT],
  [STMT_ACC_FREQ],
  [STMT_ACC_TYPE],
  [TERMS_N_CONDS],
  [METHOD_OF_PAYMENT],
  [METHOD_OF_PREMIUM_NOTICE],
  [SETTLEMENT_FREQUENCY],
  [BANK_CODE],
  [MAX_CREDIT_LIMIT],
  [ACNT_TYPE],
  [ACNT_STATUS],
  [ACNT_HOLDER_FNAME],
  [ACNT_HOLDER_MNAME],
  [ACNT_HOLDER_LNAME],
  [ACNT_SEQ],
  [EXPTD_ACC_STL_DATE]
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
  @c27 ) 
end  
