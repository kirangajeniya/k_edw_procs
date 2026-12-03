-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL3H

create procedure [sp_MSins_dboIUMPL3H]
    @c1 varchar(16),
    @c2 varchar(5),
    @c3 varchar(2),
    @c4 varchar(6),
    @c5 varchar(3),
    @c6 varchar(3)
as
begin  
 insert into [FGEN_SG].[IUMPL3H] (
  [IUWP3_POL_NO],
  [IUWP3_ITEM_NO],
  [IUWP3_SECT_NO],
  [IUWP3_COVG_CD],
  [IUWP3_INCP_ENDT_NO],
  [IUWP3_LAST_POL_ENDT_NO]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6 ) 
end  
