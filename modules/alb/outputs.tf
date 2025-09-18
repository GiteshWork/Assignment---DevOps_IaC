output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "alb_sg_id" {
  value = aws_security_group.alb_sg.id
}

output "target_group_a_arn" {
  value = aws_lb_target_group.nginx_a.arn
}

output "target_group_b_arn" {
  value = aws_lb_target_group.nginx_b.arn
}

output "listener_arn" {
  value = aws_lb_listener.http.arn
}