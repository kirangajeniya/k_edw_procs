-- Database: dbmonitor
-- Schema: dbo
-- Procedure: clear_build_log


CREATE proc clear_build_log (@db_name as varchar(50))
as
begin
set nocount on 
delete db_build_log where database_name is null
end
