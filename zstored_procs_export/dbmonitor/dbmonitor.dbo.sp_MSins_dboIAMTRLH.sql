-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIAMTRLH

create procedure [sp_MSins_dboIAMTRLH]
    @c1 varchar(10),
    @c2 numeric(6,0),
    @c3 varchar(10),
    @c4 varchar(30),
    @c5 varchar(8),
    @c6 varchar(5),
    @c7 varchar(6),
    @c8 varchar(4),
    @c9 varchar(1),
    @c10 varchar(34),
    @c11 varchar(30),
    @c12 numeric(6,0),
    @c13 numeric(6,0),
    @c14 numeric(21,6),
    @c15 numeric(21,6),
    @c16 numeric(6,0),
    @c17 varchar(3),
    @c18 varchar(1),
    @c19 varchar(1),
    @c20 varchar(4),
    @c21 varchar(4),
    @c22 varchar(10),
    @c23 varchar(46),
    @c24 numeric(6,0)
as
begin  
 insert into [FGEN_SG].[IAMTRLH] (
  [IAMRH_ACT_NO],
  [IAMRH_CREATE_DATE],
  [IAMRH_CREATE_TIME],
  [IAMRH_OPR],
  [IAMRH_TERM],
  [IAMRH_LAST_SEQ],
  [IAMRH_GL_RUN_NO],
  [IAMRH_MODULE],
  [IAMRH_PACKAGE_ID],
  [IAMRH_SOURCE_REF],
  [IAMRH_DESC],
  [IAMRH_NO_DR],
  [IAMRH_NO_CR],
  [IAMRH_AMT_DR],
  [IAMRH_AMT_CR],
  [IAMRH_TRX_DATE],
  [IAMRH_GL_PERIOD],
  [IAMRH_BATCH_FLAG],
  [IAMRH_POST_FLAG],
  [IAMRH_ERR_CD],
  [IAMRH_AC_YEAR],
  [IAMRH_VERSION],
  [IAMRH_BACKWARD_REF],
  [IAMRH_DUE_DT]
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
  @c24 ) 
end  
