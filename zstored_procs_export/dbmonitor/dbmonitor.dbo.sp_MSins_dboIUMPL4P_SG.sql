-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMPL4P_SG

create procedure [sp_MSins_dboIUMPL4P_SG]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(6),
    @c4 numeric(2,0),
    @c5 varchar(6),
    @c6 varchar(6)
as
begin  
 insert into [FGEN_SG].[IUMPL4P_SG] (
  [IUWP4_POL_NO],
  [IUWP4_POL_ENDT_NO],
  [IUWP4_COVG_CD],
  [IUWP4_COVG_SEQ],
  [IUWP4_OTHER_COVG_CD],
  [IUWP4_TAX_TYPE]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6 ) 
end  
