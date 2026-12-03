-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL2H

create procedure [sp_MSins_dboIUMPL2H]
    @c1 varchar(16),
    @c2 varchar(5),
    @c3 varchar(2),
    @c4 varchar(3),
    @c5 varchar(2),
    @c6 numeric(2,0),
    @c7 varchar(3),
    @c8 varchar(30)
as
begin  
 insert into [FGEN_SG].[IUMPL2H] (
  [IUWP2_POL_NO],
  [IUWP2_ITEM_NO],
  [IUWP2_SECT_NO],
  [IUWP2_INCP_ENDT_NO],
  [IUWP2_ITEM_STATUS],
  [IUWP2_LAST_COVG_SEQ],
  [IUWP2_LAST_POL_ENDT_NO],
  [PLANINSMAP_ID]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6,
  @c7,
  @c8 ) 
end  
