-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPLIT

create procedure [sp_MSins_dboIUMPLIT]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(12),
    @c4 varchar(2),
    @c5 numeric(6,0),
    @c6 numeric(21,6),
    @c7 numeric(21,6),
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
    @c18 varchar(8),
    @c19 varchar(1),
    @c20 varchar(1),
    @c21 varchar(4),
    @c22 varchar(1),
    @c23 varchar(4),
    @c24 numeric(12,6),
    @c25 varchar(4),
    @c26 numeric(12,6),
    @c27 numeric(21,6),
    @c28 numeric(21,6),
    @c29 numeric(21,6),
    @c30 numeric(21,6),
    @c31 numeric(21,6),
    @c32 numeric(21,6),
    @c33 numeric(21,6),
    @c34 numeric(21,6),
    @c35 numeric(21,6),
    @c36 numeric(21,6),
    @c37 numeric(21,6),
    @c38 numeric(21,6)
as
begin  
 insert into [FGEN_SG].[IUMPLIT] (
  [IUWPI_POL_NO],
  [IUWPI_POL_ENDT_NO],
  [IUWPI_ACC_CD],
  [IUWPI_INST_NO],
  [IUWPI_INST_DT],
  [IUWPI_GPREM],
  [IUWPI_DISC],
  [IUWPI_CHRGS],
  [IUWPI_STDT],
  [IUWPI_TAX],
  [IUWPI_COMM],
  [IUWPI_COMMTAX],
  [IUWPI_ORCOMM],
  [IUWPI_ORCOMMTAX],
  [IUWPI_NETPREM],
  [IUWPI_CLI_VOS],
  [IUWPI_AGT_VOS],
  [IUWPI_SOURCE_TYPE],
  [IUWP1_POST_ACC_FLG],
  [IUWP1_REVERSE_FLG],
  [IUWP1_PAY_MTHD],
  [IUWP1_RECEIVED_FLG],
  [IUWPI_PREM_CURR],
  [IUWPI_PREM_CURR_RATE],
  [IUWPI_SI_CURR],
  [IUWPI_SI_CURR_RATE],
  [IUWPI_GPREM_BASE],
  [IUWPI_NETPREM_BASE],
  [IUWPI_DISC_BASE],
  [IUWPI_CHRGS_BASE],
  [IUWPI_STDT_BASE],
  [IUWPI_TAX_BASE],
  [IUWPI_COMM_BASE],
  [IUWPI_COMMTAX_BASE],
  [IUWPI_ORCOMM_BASE],
  [IUWPI_ORCOMMTAX_BASE],
  [IUWPI_CLI_VOS_BASE],
  [IUWPI_AGT_VOS_BASE]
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
  @c38 ) 
end  
