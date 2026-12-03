-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPLIC

create procedure [sp_MSins_dboIUMPLIC]
    @c1 varchar(1),
    @c2 numeric(10,0),
    @c3 varchar(8),
    @c4 varchar(2),
    @c5 varchar(6),
    @c6 numeric(21,6),
    @c7 varchar(1),
    @c8 numeric(21,6),
    @c9 varchar(16),
    @c10 varchar(3),
    @c11 varchar(5),
    @c12 varchar(2),
    @c13 varchar(4),
    @c14 numeric(12,6)
as
begin  
 insert into [FGEN_SG].[IUMPLIC] (
  [IACOD_SERV_ID],
  [INCOD_ITEM_SYN_KEY],
  [IACOD_ACC_CD],
  [IACOD_INST_NO],
  [IACOD_COVG_CD],
  [ILTOT_COVG_BASE_AMT],
  [IAFLG_LEVEL],
  [ILTOT_COVG_HM_AMT],
  [IUWP2_POL_NO],
  [IUWP2_POL_ENDT_NO],
  [IUWP2_ITEM_NO],
  [IUWP2_SECT_NO],
  [IUWP2_PREM_CURR],
  [IUWP2_PREM_CURR_RATE]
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
  @c14 ) 
end  
