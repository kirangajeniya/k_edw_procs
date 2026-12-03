-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboFICC_S_CLAIMANT_SP

create procedure [sp_MSins_dboFICC_S_CLAIMANT_SP]
    @c1 varchar(16),
    @c2 varchar(12),
    @c3 numeric(3,0),
    @c4 varchar(2),
    @c5 varchar(4),
    @c6 varchar(20),
    @c7 numeric(5,2),
    @c8 numeric(21,6),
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
    @c20 varchar(30),
    @c21 varchar(80),
    @c22 varchar(80),
    @c23 varchar(30),
    @c24 varchar(30),
    @c25 varchar(30),
    @c26 varchar(30),
    @c27 varchar(1),
    @c28 numeric(21,6),
    @c29 numeric(21,6),
    @c30 numeric(21,6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 varchar(90)
as
begin  
 insert into [FGEN_SG].[FICC_S_CLAIMANT_SP] (
  [CLAIMNO],
  [CLIENTCD],
  [CLIENTSEQ],
  [CLIENTROLE],
  [CLIENTSUB_ROLE],
  [CLIENTREF_NO],
  [CLIENTSHARE],
  [CLIENTBAL_ORG],
  [CLIENT_PAID_ORG],
  [CLIENT_BAL_BASE],
  [CLIENT_PAID_BASE],
  [CLIENT_BAL_PRM],
  [CLIENT_PAID_PRM],
  [OUR_CLI_BAL_ORG],
  [OUR_CLI_PAID_ORG],
  [OUR_CLI_BAL_BASE],
  [OUR_CLI_PAID_BASE],
  [OUR_CLI_BAL_PRM],
  [OUR_CLI_PAID_PRM],
  [CLIENT_CONTACT],
  [CLIENT_PHONE],
  [CLIENT_FAX],
  [CLIENT_REMARKS1],
  [CLIENT_REMARKS2],
  [CLIENT_TEXT1],
  [CLIENT_TEXT2],
  [CL_SP],
  [CLIENT_SAV_BASE],
  [CLIENT_SAV_PRM],
  [CLIENT_SAV_ORG],
  [OUR_CLI_SAV_BASE],
  [OUR_CLI_SAV_PRM],
  [OUR_CLI_SAV_ORG],
  [CLIENT_AMT],
  [CLIENT_DESC]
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
  @c35 ) 
end  
