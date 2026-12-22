output "ami_id" {
  value = module.amis.ami_id
}
output "cluster_public_ip" {
  value = aws_eip.cluster_eip.*.public_ip
}
output "member_a_public_ip" {
  value = aws_eip.member_a_eip.*.public_ip
}
output "member_b_public_ip" {
  value = aws_eip.member_b_eip.*.public_ip
}
output "member_a_eni" {
  value = aws_network_interface.member_a_external_eni.id
}
output "member_a_ssh" {
  value = format("ssh -i %s admin@%s", var.key_name, (var.allocate_public_IP ? aws_eip.member_a_eip[0].public_ip : aws_network_interface.member_a_external_eni.private_ip))
}
output "member_b_ssh" {
  value = format("ssh -i %s admin@%s", var.key_name, (var.allocate_public_IP ? aws_eip.member_b_eip[0].public_ip : aws_network_interface.member_b_external_eni.private_ip))
}
output "member_a_url" {
  value = format("https://%s", (var.allocate_public_IP ? aws_eip.member_a_eip[0].public_ip : aws_network_interface.member_a_external_eni.private_ip))
}
output "member_b_url" {
  value = format("https://%s", (var.allocate_public_IP ? aws_eip.member_b_eip[0].public_ip : aws_network_interface.member_b_external_eni.private_ip))
}
output "member_b_eni" {
  value = aws_network_interface.member_b_external_eni.id
}
output "ec2_vpc_endpoint_id" {
  value = try(aws_vpc_endpoint.ec2[0].id, null)
}

output "member_a_internal_eni" {
  value = aws_network_interface.member_a_internal_eni.id
}
