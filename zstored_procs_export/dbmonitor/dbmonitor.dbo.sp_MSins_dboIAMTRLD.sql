-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAMTRLD

create procedure [sp_MSins_dboIAMTRLD]
    @c1 varchar(10),
    @c2 varchar(5),
    @c3 varchar(5),
    @c4 varchar(4),
    @c5 varchar(4),
    @c6 numeric(21,6),
    @c7 numeric(12,6),
    @c8 numeric(17,2),
    @c9 varchar(1),
    @c10 varchar(4),
    @c11 numeric(21,6),
    @c12 varchar(10),
    @c13 varchar(10),
    @c14 varchar(5),
    @c15 varchar(5),
    @c16 varchar(5),
    @c17 varchar(5),
    @c18 varchar(20),
    @c19 varchar(5),
    @c20 varchar(27),
    @c21 varchar(2),
    @c22 varchar(4),
    @c23 varchar(4),
    @c24 varchar(4),
    @c25 varchar(4),
    @c26 varchar(4),
    @c27 varchar(1),
    @c28 varchar(6),
    @c29 varchar(5),
    @c30 varchar(4),
    @c31 varchar(2),
    @c32 varchar(1),
    @c33 varchar(1),
    @c34 varchar(1),
    @c35 varchar(10),
    @c36 varchar(2),
    @c37 varchar(50),
    @c38 varchar(1),
    @c39 varchar(3),
    @c40 varchar(3)
as
begin  
 insert into [FGEN_SG].[IAMTRLD] (
  [IAMRD_ACT_NO],
  [IAMRD_SEQ],
  [IAMRD_HOA],
  [IAMRD_TRAX_TP],
  [IAMRD_ORG_CURR],
  [IAMRD_ORG_AMT],
  [IAMRD_CURR_RT],
  [IAMRD_BASE_AMT],
  [IAMRD_DC_IND],
  [IAMRD_GL_CURR],
  [IAMRD_GL_AMT],
  [IAMRD_GL_AC_CD],
  [IAMRD_T1],
  [IAMRD_T2],
  [IAMRD_T3],
  [IAMRD_T4],
  [IAMRD_T5],
  [IAMRD_COMMENTS],
  [IAMRD_T6],
  [IAMRD_KEY],
  [IAMRD_RI_TP],
  [IAMRD_BUS_TP],
  [IAMRD_DOM],
  [IAMRD_UWYR],
  [IAMRD_PRD_CD],
  [IAMRD_ACC_YR],
  [IAMRD_TEM_BUS3],
  [IAMRD_COV_CD],
  [IAMRD_T0],
  [IAMRD_LOSS_YR],
  [IAMRD_BR_CD],
  [IAMRD_GL_CAT_CD],
  [IAMRD_CLI_TYPE],
  [IAMRD_AGE_BAND],
  [IAMRD_VERSION],
  [IAMRD_ENDT_TP],
  [IAMRD_BACKWARD_REF],
  [IAMRD_TAX_TP],
  [IAMRD_BANK_CD],
  [IAMRD_GL_PERIOD]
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
