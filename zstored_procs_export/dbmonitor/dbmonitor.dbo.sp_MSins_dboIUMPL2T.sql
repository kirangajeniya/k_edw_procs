-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL2T

create procedure [sp_MSins_dboIUMPL2T]
    @c1 varchar(16),
    @c2 varchar(5),
    @c3 varchar(2),
    @c4 varchar(3),
    @c5 varchar(100),
    @c6 varchar(15),
    @c7 text,
    @c8 text,
    @c9 numeric(4,0),
    @c10 char(1),
    @c11 char(1),
    @c12 varchar(2),
    @c13 numeric(4,0),
    @c14 numeric(4,0),
    @c15 numeric(4,0),
    @c16 char(1)
as
begin  
 insert into [FGEN_SG].[IUMPL2T] (
  [IUWP2_POL_NO],
  [IUWP2_ITEM_NO],
  [IUWP2_SECT_NO],
  [IUWP2_POL_ENDT_NO],
  [IUWP2_TR_TRVL_CTRY_CD],
  [IUWP2_TR_TRVL_TYPE_CD],
  [IUWP2_TR_INS_DEFN_DTL],
  [IUWP2_TR_INS_ELG],
  [IUWP2_TR_UNNAMED_PAX_CNT],
  [IUWP2_TR_DTL_AVAIL_FLG],
  [IUWP2_TR_PRIVLG_APPLY_FLG],
  [IUWP2_TR_PREM_TYPE],
  [IUWP2_TR_PAX_CNT],
  [IUWP2_TR_TRV_TOTAL_TRIP],
  [IUWP2_TR_AVG_DURN_PER_TRIP],
  [IUWP2_TR_INS_TRVL_FLG]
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
  @c16 ) 
end  
