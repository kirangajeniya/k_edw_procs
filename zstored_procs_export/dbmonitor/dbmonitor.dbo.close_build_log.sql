-- Database: dbmonitor
-- Schema: dbo
-- Procedure: close_build_log

CREATE proc close_build_log (@db_name as  varchar(50))
as
begin
set nocount on 
update db_build_log set database_name = @db_name where database_name is null
end
