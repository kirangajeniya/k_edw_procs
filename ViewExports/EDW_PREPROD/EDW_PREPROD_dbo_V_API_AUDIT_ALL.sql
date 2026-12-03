
CREATE VIEW dbo.V_API_AUDIT_ALL
as
   select * from dbo.V_API_AUDIT_ASSOC_CREATES
   union all
   select * from dbo.V_API_AUDIT_ASSOC_DELETES
   union all
   select * from dbo.V_API_AUDIT_DESCRIPTOR_CREATES
   union all
   select * from dbo.V_API_AUDIT_DESCRIPTOR_DELETES
   union all
   select * from dbo.V_API_AUDIT_IDENTIFIER_CREATES
   union all
   select * from dbo.V_API_AUDIT_IDENTIFIER_DELETES

