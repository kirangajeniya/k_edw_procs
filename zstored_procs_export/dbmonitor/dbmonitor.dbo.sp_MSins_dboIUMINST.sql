-- Database: dbmonitor
-- Schema: dbo
-- Procedure: sp_MSins_dboIUMINST

create procedure [sp_MSins_dboIUMINST]
    @c1 varchar(16),
    @c2 varchar(3),
    @c3 varchar(2),
    @c4 numeric(6,0),
    @c5 numeric(11,7),
    @c6 varchar(4)
as
begin  
 insert into [FGEN_SG].[IUMINST] (
  [IUWP1_POL_NO],
  [IUWP1_POL_ENDT_NO],
  [IUWP1_INST_NO],
  [IUWP1_INST_DT],
  [IUWP1_INST_PER],
  [IUWP1_PAY_MTD]
 ) values (
  @c1,
  @c2,
  @c3,
  @c4,
  @c5,
  @c6 ) 
end  
